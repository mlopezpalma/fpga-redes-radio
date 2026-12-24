"""Modelo de la solución 24-e10-contadores (el mismo de 24a, más la cuenta de los contadores): una SDRAM SDR que guarda los datos y comprueba los tiempos.

La memoria es la EM638325 de la Colorlight i5 (Etron, «EM638325 2M x 32 bit Synchronous DRAM», Rev. 3.2,
agosto de 2015): 4 bancos de 2048 filas × 256 columnas × 32 bits, tiempos de la tabla 16 (grado -6).
El modelo recibe cada orden con el ciclo en que la muestrea la memoria y levanta ViolacionTiempo si no
se respeta tRCD, tRP, tRAS, tRC, tRRD, tWR, tRFC, tMRD, el intervalo de refresco, la inicialización
o el giro del bus de datos. Las lecturas devuelven el dato que la memoria pondrá CL ciclos después.

La dirección de palabra del controlador es {fila, banco, columna}: dir = (fila·B + banco)·C + columna.
"""
import math

BANCOS, FILAS, COLUMNAS, ANCHO = 4, 2048, 256, 32

# Tabla 16 de la hoja de datos, grado -6 (166 MHz con CL = 3; con CL = 2, tCK ≥ 10 ns)
TIEMPOS_NS = {"tRC": 60, "tRCD": 18, "tRP": 18, "tRRD": 12, "tRAS": 42, "tRFC": 60}
TIEMPOS_TCK = {"tWR": 2, "tMRD": 2}
TREFI_US = 15.6           # 4096 refrescos cada 64 ms
TINIT_US = 200            # reloj estable antes de la primera orden (nota 11)
TCK_MIN_CL2_NS = 10       # grado -6: con CL = 2 el reloj no pasa de 100 MHz


def ciclos(f_mhz):
    """Los tiempos de la hoja de datos en ciclos de un reloj de f_mhz: ⌈t·f⌉ (los parámetros del RTL)."""
    tck = 1e3 / f_mhz
    c = {k: math.ceil(v / tck - 1e-9) for k, v in TIEMPOS_NS.items()}
    c.update(TIEMPOS_TCK)
    c["CL"] = 2 if tck >= TCK_MIN_CL2_NS else 3
    c["tREFI"] = int(TREFI_US * f_mhz)
    c["tINIT"] = int(TINIT_US * f_mhz)
    return c


PARAMETROS_100 = ciclos(100)   # los valores por defecto de rtl/sdram_ctrl.v


def dir_palabra(fila, banco, col):
    return (fila * BANCOS + banco) * COLUMNAS + col


def separa(dir_):
    return dir_ // (BANCOS * COLUMNAS), (dir_ // COLUMNAS) % BANCOS, dir_ % COLUMNAS


def valor_inicial(dir_):
    """Contenido de una palabra nunca escrita: un número fijo por dirección (no cero, para ver errores)."""
    return (dir_ * 2654435761 + 0x5A5A5A5A) & 0xFFFFFFFF


def enmascara(viejo, nuevo, mas):
    """Escritura con DQM: el bit k de mas a 1 deja el byte k como estaba."""
    v = viejo
    for k in range(ANCHO // 8):
        if not (mas >> k) & 1:
            m = 0xFF << (8 * k)
            v = (v & ~m) | (nuevo & m)
    return v & 0xFFFFFFFF


class ViolacionTiempo(Exception):
    pass


# órdenes por (ras_n, cas_n, we_n), con cs_n = 0
ORDENES = {(1, 1, 1): "NOP", (0, 1, 1): "ACT", (1, 0, 1): "READ", (1, 0, 0): "WRITE",
           (0, 1, 0): "PRE", (0, 0, 1): "REF", (0, 0, 0): "MRS", (1, 1, 0): "BST"}
LEJOS = -10 ** 9


class Sdram:
    def __init__(self, p=None, margen_ref=None):
        self.p = dict(p or PARAMETROS_100)
        p = self.p
        # el controlador pide el refresco cada tREFI y lo da en cuanto cierra los bancos
        self.margen_ref = margen_ref if margen_ref is not None else p["tRAS"] + p["tWR"] + p["tRP"] + 4
        self.datos = {}
        self.activa = [None] * BANCOS            # fila abierta o None
        self.t_act = [LEJOS] * BANCOS
        self.t_pre = [LEJOS] * BANCOS
        self.t_esc = [LEJOS] * BANCOS            # último dato escrito (para tWR)
        self.t_act_cual = LEJOS
        self.t_ref = LEJOS
        self.t_mrs = LEJOS
        self.t_lec = LEJOS
        self.t_reset = None
        self.refrescos = []
        self.precargado = False
        self.mrs = None
        self.historial = []                      # (t, orden, banco, a)
        self.cuenta = {k: 0 for k in ORDENES.values()}

    # ------------------------------------------------------------ utilidades
    def _falla(self, t, texto):
        raise ViolacionTiempo(f"ciclo {t}: {texto}")

    def _al_menos(self, t, desde, ciclos_, nombre):
        if t - desde < ciclos_:
            self._falla(t, f"{nombre}: {t - desde} ciclos, mínimo {ciclos_}")

    def lee(self, dir_):
        return self.datos.get(dir_, valor_inicial(dir_))

    def reset(self, t):
        self.t_reset = t

    def iniciada(self):
        return self.mrs is not None and len(self.refrescos) >= 2

    # ------------------------------------------------------------ una orden
    def orden(self, t, cs_n, ras_n, cas_n, we_n, ba=0, a=0, dq=0, dqm=0):
        """Aplica la orden muestreada en el ciclo t. Devuelve el dato leído (lo pone CL ciclos
        después) o None."""
        if cs_n:
            return None
        o = ORDENES[(ras_n, cas_n, we_n)]
        if o == "NOP":
            return None
        self.cuenta[o] += 1
        self.historial.append((t, o, ba, a))
        p = self.p
        if self.t_reset is not None and t - self.t_reset < p["tINIT"]:
            self._falla(t, f"{o} antes de los {p['tINIT']} ciclos de la inicialización")
        if o == "BST":
            self._falla(t, "BURST STOP no se usa con ráfaga de 1")
        if o in ("ACT", "READ", "WRITE") and not self.iniciada():
            self._falla(t, f"{o} sin la inicialización completa (PRE, 2 REF y MRS)")
        if o == "PRE":
            bancos = range(BANCOS) if (a >> 10) & 1 else [ba]
            for b in bancos:
                if self.activa[b] is None:
                    continue
                self._al_menos(t, self.t_act[b], p["tRAS"], f"tRAS del banco {b}")
                self._al_menos(t, self.t_esc[b], p["tWR"], f"tWR del banco {b}")
                self.activa[b] = None
                self.t_pre[b] = t
            self.precargado = True
        elif o == "ACT":
            if self.activa[ba] is not None:
                self._falla(t, f"ACT en el banco {ba}, que ya tiene la fila {self.activa[ba]} abierta")
            self._al_menos(t, self.t_pre[ba], p["tRP"], f"tRP del banco {ba}")
            self._al_menos(t, self.t_act[ba], p["tRC"], f"tRC del banco {ba}")
            self._al_menos(t, self.t_act_cual, p["tRRD"], "tRRD")
            self._al_menos(t, self.t_ref, p["tRFC"], "tRFC")
            self._al_menos(t, self.t_mrs, p["tMRD"], "tMRD")
            if not 0 <= a < FILAS:
                self._falla(t, f"fila {a} fuera de rango")
            self.activa[ba] = a
            self.t_act[ba] = self.t_act_cual = t
        elif o in ("READ", "WRITE"):
            if self.activa[ba] is None:
                self._falla(t, f"{o} en el banco {ba}, que no tiene fila abierta")
            self._al_menos(t, self.t_act[ba], p["tRCD"], f"tRCD del banco {ba}")
            self._al_menos(t, self.t_mrs, p["tMRD"], "tMRD")
            col = a & 0xFF
            d = dir_palabra(self.activa[ba], ba, col)
            leido = None
            if o == "WRITE":
                self._al_menos(t, self.t_lec, p["CL"] + 1, "giro del bus (READ → WRITE)")
                self.datos[d] = enmascara(self.lee(d), dq, dqm)
                self.t_esc[ba] = t
            else:
                if dqm:
                    self._falla(t, "READ con DQM alto: la memoria no sacaría el dato")
                leido = self.lee(d)
                self.t_lec = t
            if (a >> 10) & 1:                     # autoprecarga
                t_int = t + (p["tWR"] if o == "WRITE" else 1)
                if t_int - self.t_act[ba] < p["tRAS"]:
                    self._falla(t, f"autoprecarga antes de tRAS en el banco {ba}")
                self.activa[ba] = None
                self.t_pre[ba] = t_int
            return leido
        elif o == "REF":
            if any(f is not None for f in self.activa):
                self._falla(t, "REF con algún banco abierto")
            if not self.precargado:
                self._falla(t, "REF sin PRECHARGE previo")
            for b in range(BANCOS):
                self._al_menos(t, self.t_pre[b], p["tRP"], f"tRP antes de REF (banco {b})")
                self._al_menos(t, self.t_act[b], p["tRC"], f"tRC antes de REF (banco {b})")
            self._al_menos(t, self.t_ref, p["tRFC"], "tRFC")
            self._al_menos(t, self.t_mrs, p["tMRD"], "tMRD")
            if self.iniciada() and self.refrescos:
                hueco = t - self.refrescos[-1]
                if hueco > p["tREFI"] + self.margen_ref:
                    self._falla(t, f"{hueco} ciclos entre refrescos (tREFI = {p['tREFI']})")
            self.refrescos.append(t)
            self.t_ref = t
        elif o == "MRS":
            if any(f is not None for f in self.activa):
                self._falla(t, "MRS con algún banco abierto")
            self._al_menos(t, self.t_ref, p["tRFC"], "tRFC antes de MRS")
            for b in range(BANCOS):
                self._al_menos(t, self.t_pre[b], p["tRP"], "tRP antes de MRS")
            if a & 0x7 != 0 or (a >> 3) & 1 or (a >> 4) & 0x7 != p["CL"] or (a >> 7) & 0x3:
                self._falla(t, f"registro de modo {a:#x}: se espera ráfaga 1, secuencial, CL = {p['CL']}")
            self.mrs = a
            self.t_mrs = t
        return None

    def fin(self, t):
        """Al acabar la prueba: el último refresco no puede quedar más lejos que tREFI + margen."""
        if self.iniciada() and t - self.refrescos[-1] > self.p["tREFI"] + self.margen_ref:
            self._falla(t, f"{t - self.refrescos[-1]} ciclos desde el último refresco")


def contadores_esperados(sd):
    """Las órdenes que vio la memoria, para comprobar los contadores del ejercicio 23.10. Cada petición en
    conflicto da exactamente un PRE de un banco (A10 = 0); cada petición da un READ o un WRITE; cada ACT es de
    una petición con el banco cerrado o en conflicto, salvo que un refresco cierre el banco entre su ACT y su
    READ, y entonces la petición necesita otro ACT (como mucho uno más por refresco)."""
    pre = sum(1 for _, o, _, a in sd.historial if o == "PRE" and not (a >> 10) & 1)
    return {"pre": pre, "act": sd.cuenta["ACT"], "col": sd.cuenta["READ"] + sd.cuenta["WRITE"],
            "ref": sd.cuenta["REF"]}


# ---------------------------------------------------------------- caudal teórico del controlador
def ciclos_aleatorio(p=None, abierta=True, b=BANCOS):
    """Ciclos medios por lectura a direcciones al azar (fila distinta casi siempre), sin refresco.
    Fila abierta: PRE, tRP, ACT, tRCD, READ; si cae en el mismo banco (prob. 1/B) la PRE espera a tRAS.
    Autoprecarga: ACT, tRCD, READ con AP; el mismo banco espera a tRAS y tRP de la precarga interna."""
    p = p or PARAMETROS_100
    if abierta:
        otro = p["tRP"] + p["tRCD"] + 1
        mismo = p["tRP"] + max(p["tRCD"] + 1, p["tRAS"], p["tRC"] - p["tRP"])
    else:
        lec = max(p["tRCD"], p["tRAS"] - 1)       # el READ con AP espera hasta poder cerrar tras tRAS
        otro = lec + 1                            # ACT del banco siguiente justo tras el READ
        mismo = max(lec + 1 + p["tRP"], p["tRC"])
    return (1 - 1 / b) * otro + mismo / b


def ciclos_refresco(p=None):
    """Ciclos perdidos en cada refresco con los bancos ya cerrables: PRE de todos, tRP, REF y tRFC."""
    p = p or PARAMETROS_100
    return 1 + p["tRP"] + p["tRFC"]


def eficiencia_secuencial(p=None, abierta=True, n=4096):
    """Fracción de ciclos con dato en lecturas consecutivas: un dato por ciclo dentro de la fila;
    al cambiar de fila se pierden tRCD ciclos (banco cerrado) o tRP + tRCD (otra fila abierta)."""
    p = p or PARAMETROS_100
    if not abierta:                               # cada palabra, ACT y READ con AP en el mismo banco
        return 1 / ciclos_aleatorio(p, abierta=False, b=1)
    filas = n / COLUMNAS
    primeras = min(filas, BANCOS)                 # bancos que se abren por primera vez
    extra = primeras * p["tRCD"] + (filas - primeras) * (p["tRP"] + p["tRCD"])
    return n / (n + extra)


def autoprueba():
    """Secuencias que violan cada tiempo: el modelo debe detectarlas todas (las usa el banco)."""
    p = PARAMETROS_100

    def iniciada():
        m = Sdram(p)
        m.reset(0)
        t = p["tINIT"]
        m.orden(t, 0, 0, 1, 0, a=1 << 10)                      # PRE de todos
        m.orden(t + p["tRP"], 0, 0, 0, 1)                      # REF
        m.orden(t + p["tRP"] + p["tRFC"], 0, 0, 0, 1)          # REF
        t2 = t + p["tRP"] + 2 * p["tRFC"]
        m.orden(t2, 0, 0, 0, 0, a=p["CL"] << 4)                # MRS
        return m, t2 + p["tMRD"]

    casos = {}

    def caso(nombre, f):
        try:
            f()
            casos[nombre] = False
        except ViolacionTiempo:
            casos[nombre] = True

    def bien():
        m, t = iniciada()
        m.orden(t, 0, 0, 1, 1, ba=1, a=7)                      # ACT
        m.orden(t + p["tRCD"], 0, 1, 0, 0, ba=1, a=3, dq=0x1234)
        r = m.orden(t + p["tRCD"] + 1, 0, 1, 0, 1, ba=1, a=3)
        assert r == 0x1234
        m.orden(t + p["tRAS"], 0, 0, 1, 0, ba=1)               # PRE
        m.orden(t + p["tRAS"] + p["tRP"], 0, 0, 1, 1, ba=1, a=8)

    def trcd():
        m, t = iniciada()
        m.orden(t, 0, 0, 1, 1, ba=0, a=1)
        m.orden(t + p["tRCD"] - 1, 0, 1, 0, 1, ba=0, a=0)

    def trp():
        m, t = iniciada()
        m.orden(t, 0, 0, 1, 1, ba=0, a=1)
        m.orden(t + p["tRAS"], 0, 0, 1, 0, ba=0)
        m.orden(t + p["tRAS"] + p["tRP"] - 1, 0, 0, 1, 1, ba=0, a=2)

    def tras():
        m, t = iniciada()
        m.orden(t, 0, 0, 1, 1, ba=0, a=1)
        m.orden(t + p["tRAS"] - 1, 0, 0, 1, 0, ba=0)

    def trfc():
        m, t = iniciada()
        m.orden(t + 2000, 0, 0, 0, 1)
        m.orden(t + 2000 + p["tRFC"] - 1, 0, 0, 1, 1, ba=0, a=1)

    def twr():
        m, t = iniciada()
        m.orden(t, 0, 0, 1, 1, ba=2, a=1)
        m.orden(t + p["tRAS"] - 1, 0, 1, 0, 0, ba=2, a=0, dq=5)
        m.orden(t + p["tRAS"] + p["tWR"] - 2, 0, 0, 1, 0, ba=2)

    def bus():
        m, t = iniciada()
        m.orden(t, 0, 0, 1, 1, ba=0, a=1)
        m.orden(t + p["tRCD"], 0, 1, 0, 1, ba=0, a=0)
        m.orden(t + p["tRCD"] + p["CL"], 0, 1, 0, 0, ba=0, a=1, dq=9)

    def refresco():
        m, t = iniciada()
        m.orden(t + p["tREFI"] + m.margen_ref + 1, 0, 0, 0, 1)

    def sin_iniciar():
        m = Sdram(p)
        m.reset(0)
        m.orden(p["tINIT"], 0, 0, 1, 1, ba=0, a=0)

    def pronto():
        m = Sdram(p)
        m.reset(0)
        m.orden(p["tINIT"] - 1, 0, 0, 1, 0, a=1 << 10)

    caso("correcta", bien)
    for n, f in (("tRCD", trcd), ("tRP", trp), ("tRAS", tras), ("tRFC", trfc), ("tWR", twr),
                 ("giro del bus", bus), ("refresco tardío", refresco), ("sin inicializar", sin_iniciar),
                 ("antes de 200 µs", pronto)):
        caso(n, f)
    return casos


if __name__ == "__main__":
    print(PARAMETROS_100)
    print(autoprueba())
    for ab in (True, False):
        print("abierta" if ab else "autoprecarga", ciclos_aleatorio(abierta=ab), eficiencia_secuencial(abierta=ab))
