"""Modelo bit a bit y ciclo a ciclo de 54a-motor-red: el motor de red densa programable.

La red es una lista de capas; cada capa, un diccionario con
    W   : pesos enteros con signo de 8 bits, forma (M, N)
    b   : sesgos enteros (M,); en las capas con ReLU ya llevan + 2^(S-1) (redondeo)
    S   : desplazamiento de la requantización
    ult : True en la última capa (sus acumuladores son los logits)
y la inferencia en enteros es, capa a capa,
    a = b + W·x,    x' = min(max(a >> S, 0), 255)     (>> aritmético; ReLU y saturación)
y en la última, clase = el primer k con el a mayor (argmax; en un empate gana el índice menor).

compila() traduce la red a lo que el motor lee: la tabla de descriptores, los sesgos y la imagen
de la memoria externa de pesos (los pesos de cada pasada, P neuronas por palabra, igual que en
53a). ciclos() es el modelo de tiempos: repite, flanco a flanco, el control, el buscador de
pesos, la FIFO y la memoria externa con latencia L y una palabra cada `cada` ciclos, y da los
ciclos desde la última palabra de la entrada hasta val_sal y las burbujas (ciclos de cálculo
sin peso). ciclos_formula() y lam() son las fórmulas del capítulo.
"""
import math

import numpy as np

P, LP = 8, 3            # MAC por ciclo
AA, AB, AD = 8, 6, 3    # bits de dirección: activaciones, sesgos, descriptores
AF, T = 6, 16           # FIFO de 2^AF palabras; ráfagas de hasta T palabras
BACC = 32               # acumulador y sesgos
NZ = 16                 # logits como máximo
ZONA = 1 << (AA - 1)    # segunda zona del doble búfer de activaciones (en palabras)
C_DESC, C_DRENA = 4, 4  # ciclos por capa: leer el descriptor y vaciar el pipeline


def pasadas(m, p=P):
    return -(-m // p)


# ---------------------------------------------------------------- la red en enteros
def red(X, capas):
    """Inferencia en enteros de un lote X (n, N0). Devuelve (clase, punt, z)."""
    x = np.asarray(X, np.int64)
    for c in capas:
        a = x @ np.asarray(c["W"], np.int64).T + np.asarray(c["b"], np.int64)
        if c["ult"]:
            clase = np.argmax(a, axis=1)
            return clase, a[np.arange(len(a)), clase], a
        x = np.clip(a >> c["S"], 0, 255)
    raise ValueError("la red no tiene última capa")


# ---------------------------------------------------------------- el «compilador»
def compila(capas, p=P):
    """Red → {'desc': palabras de 32 bits, 'sesgos': {índice: valor}, 'memoria': palabras de 8p bits}.

    Doble búfer: la capa l lee de la zona l mod 2 y escribe en la otra. Los pesos de cada capa
    van seguidos en la memoria externa, pasada a pasada y entrada a entrada (la neurona q·p + k
    en el byte k), y los sesgos de cada pasada en una palabra de p sesgos."""
    desc, sesgos, memoria = [], {}, []
    bb = 0
    assert len(capas) <= 1 << AD and capas[-1]["ult"]
    for l, c in enumerate(capas):
        W = np.asarray(c["W"], np.int64)
        m, n = W.shape
        npas = pasadas(m, p)
        xb, yb = (0, ZONA) if l % 2 == 0 else (ZONA, 0)
        assert pasadas(n, p) <= ZONA and npas <= ZONA, "la capa no cabe en una zona"
        assert bb + npas <= 1 << AB, "no caben los sesgos"
        assert not c["ult"] or m <= NZ
        assert npas * n < 1 << 20, "demasiados pesos en una capa"
        wb = len(memoria)
        for q in range(npas):
            for i in range(n):
                v = 0
                for k in range(p):
                    j = q * p + k
                    v |= (int(W[j, i]) & 0xFF if j < m else 0) << (8 * k)
                memoria.append(v)
        for j, v in enumerate(c["b"]):
            sesgos[bb * p + j] = int(v) & ((1 << BACC) - 1)
        S = 0 if c["ult"] else c["S"]
        desc += [wb, (m << 16) | n,
                 (int(c["ult"]) << 31) | (S << 24) | (bb << 16) | (yb << 8) | xb,
                 npas * n]                    # palabras de pesos: el hardware no multiplica
        bb += npas
    return {"desc": desc, "sesgos": sesgos, "memoria": memoria}


def escrituras(prog):
    """Escrituras del puerto de configuración: (cfg_dir, cfg_dato)."""
    return [(k, v) for k, v in enumerate(prog["desc"])] + \
           [((1 << 11) | j, v) for j, v in sorted(prog["sesgos"].items())]


def palabras_entrada(x, p=P):
    """Un vector de entrada → palabras de 8p bits, la entrada p·m + k en el byte k."""
    x = [int(v) for v in x] + [0] * (pasadas(len(x), p) * p - len(x))
    return [sum(x[m * p + k] << (8 * k) for k in range(p)) for m in range(len(x) // p)]


def forma(capas):
    return [(np.shape(c["W"])[1], np.shape(c["W"])[0]) for c in capas]   # (N, M)


# ---------------------------------------------------------------- memoria externa
class Memoria:
    """Memoria de pesos por ráfagas: una petición aceptada en el flanco t da su primera palabra
    en el flanco t + L y las demás cada `cada` ciclos, sin adelantar a la ráfaga anterior."""

    def __init__(self, palabras, latencia=1, cada=1):
        self.pal, self.L, self.cada = palabras, latencia, cada
        self.llegan = {}            # flanco → palabra
        self.ultimo = -10 ** 9

    def acepta(self, t, dire, lon):
        t0 = max(t + self.L, self.ultimo + self.cada)
        for j in range(lon):
            self.llegan[t0 + j * self.cada] = self.pal[dire + j]
        self.ultimo = t0 + (lon - 1) * self.cada

    def dato(self, t):
        """La palabra que el motor captura en el flanco t, o None."""
        return self.llegan.pop(t, None)


# ---------------------------------------------------------------- modelo de tiempos
def ciclos(dims, latencia=1, cada=1, p=P, fifo=1 << AF, rafaga=T, acepta=None, registro=None):
    """Ciclos de una inferencia, flanco a flanco, como en rtl/motor.v.

    dims: [(N, M)] de cada capa. Devuelve (ciclos, burbujas): de la última palabra de la entrada
    a val_sal, y los ciclos de cálculo que esperan un peso. La entrada llega seguida. Si se da
    una lista `registro`, se le añade por ciclo (estado, capa, emite, llega una palabra, reservado)."""
    K = [pasadas(m, p) * n for n, m in dims]
    npal = pasadas(dims[0][0], p)
    mem = Memoria([0] * sum(K), latencia, cada)
    # control
    est, c, d, i, q, nw, k = "IMAGEN", 0, 0, 0, 0, 0, 0
    # buscador
    fe, fc, fd, resto, fult, pide, lon, fdir = "PARA", 0, 0, 0, False, False, 0, 0
    reservado, ocup = 0, 0
    tub = [(False, False, False)] * 3       # fichas en las etapas 1, 2 y 3: (válida, última i, última q)
    fin = uqf = False
    t, t0, burbujas = 0, None, 0
    while True:
        t += 1
        N, M = dims[d]
        npas = pasadas(M, p)
        hay = ocup > 0
        emite = est == "CALC" and hay
        burbujas += est == "CALC" and not hay
        llega = mem.dato(t) is not None
        ac = pide and (acepta(t) if acepta else True)
        if registro is not None:
            registro.append((est, d, emite, llega, reservado))
        arranca = est == "IMAGEN" and nw == 0
        # buscador (registros)
        n_fe, n_fc, n_fd, n_resto, n_fult, n_pide, n_lon, n_fdir = fe, fc, fd, resto, fult, pide, lon, fdir
        if fe == "PARA":
            if arranca:
                n_fd, n_fc, n_fe = 0, 0, "DESC"
        elif fe == "DESC":
            n_fc = fc + 1
            if fc == 3:
                n_resto, n_fult, n_fc, n_fe = K[fd], fd == len(dims) - 1, 0, "PIDE"
        else:
            if ac:
                n_pide, n_resto, n_fdir = False, resto - lon, fdir + lon
                mem.acepta(t, fdir, lon)
            elif not pide:
                if resto == 0:
                    if fult:
                        n_fe = "PARA"
                    else:
                        n_fd, n_fe = fd + 1, "DESC"
                elif reservado + min(resto, rafaga) <= fifo:
                    n_pide, n_lon = True, min(resto, rafaga)
        reservado += (lon if ac else 0) - emite
        ocup += llega - emite
        # pipeline: la ficha emitida ahora sale como «fin» tres flancos después
        n_fin = tub[2][0] and tub[2][1]
        n_uqf = tub[2][2]
        tub = [(emite, i == N - 1, q == npas - 1)] + tub[:2]
        # control
        val = False
        if est == "IMAGEN":
            nw += 1
            if nw == npal:
                est, t0 = "CALC", t
        elif est == "DESC":
            c += 1
            if c == C_DESC:
                c, i, q = 0, 0, 0
                est = "CALC"
        elif est == "CALC":
            if hay:
                if i == N - 1:
                    i = 0
                    if q == npas - 1:
                        est = "DRENA"
                    else:
                        q += 1
                else:
                    i += 1
        elif est == "DRENA":
            if fin and uqf:
                if d == len(dims) - 1:
                    est, k = "ARGMAX", 0
                else:
                    est, d = "DESC", d + 1
        else:
            k += 1
            if k == M:
                val = True
        fe, fc, fd, resto, fult, pide, lon, fdir = n_fe, n_fc, n_fd, n_resto, n_fult, n_pide, n_lon, n_fdir
        fin, uqf = n_fin, n_uqf
        if val:
            return t - t0, burbujas


# ---------------------------------------------------------------- fórmulas del capítulo
def palabras(dims, p=P):
    return sum(pasadas(m, p) * n for n, m in dims)


def ciclos_calculo(dims, p=P):
    """Sin esperas: ΣK + (C_DRENA + C_DESC)(capas − 1) + C_DRENA + M_último."""
    return palabras(dims, p) + (C_DRENA + C_DESC) * (len(dims) - 1) + C_DRENA + dims[-1][1]


def lam(latencia, cada=1, fifo=1 << AF, rafaga=T, c=2):
    """Palabras por ciclo que sostiene la ventana de crédito: min(1, β, D/(L + T/β + c)), con β = 1/cada
    y c = 2 ciclos de la petición (se registra y se acepta)."""
    return min(1.0, 1.0 / cada, fifo / (latencia + rafaga * cada + c))


def ciclos_formula(dims, latencia=1, cada=1, p=P, fifo=1 << AF, rafaga=T):
    """C ≈ C_calc + (K − K_pre)(1/λ − 1): las palabras que no llegaron durante la carga de la entrada
    se pagan al ritmo λ en vez de a una por ciclo. K_pre: las que llegan mientras entra la entrada."""
    K = palabras(dims, p)
    npal = pasadas(dims[0][0], p)
    lm = lam(latencia, cada, fifo, rafaga)
    k_pre = min(fifo, max(0, npal - latencia - 7) / cada)
    return ciclos_calculo(dims, p) + (K - k_pre) * (1 / lm - 1)
