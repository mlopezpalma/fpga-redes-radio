"""Modelo de referencia del CIC diezmador de 29a (bit a bit igual que rtl/cic_dec.v y rtl/cic_dec.vhd).

N integradores a la tasa de entrada, un diezmador por R y N peines de retardo diferencial M a la tasa de salida.
Todos los registros tienen B = WIN + N·ceil(log2(R·M)) bits (Hogenauer) y dan la vuelta (complemento a dos);
la salida son los WOUT bits altos (truncamiento). Los integradores están segmentados: el integrador j suma el
valor que tenía el j−1 en el ciclo anterior, lo que solo añade un retardo. Las funciones de poda (Hogenauer,
1981) sirven al texto y al ejercicio 9; el diseño de 29a no poda.
Uso: python modelo.py [R N M WIN WOUT]  → imprime B y la poda de Hogenauer.
"""
import math
import sys

R, N, M = 16, 4, 1      # diezmado, etapas y retardo diferencial
WIN, WOUT = 16, 16      # bits de entrada y de salida
LATENCIA = N + 2        # flancos desde la R-ésima entrada (incluido el que la toma) hasta y_val


def log2_techo(v):
    return (v - 1).bit_length()


def bits(r=R, n=N, m=M, win=WIN):
    """Bits de los registros: WIN + N·ceil(log2(R·M)) (el $clog2 del HDL)."""
    return win + n * log2_techo(r * m)


def envuelve(v, b):
    """Los b bits bajos de v leídos en complemento a dos: lo que guarda un registro de b bits."""
    v &= (1 << b) - 1
    return v - (1 << b) if v >> (b - 1) else v


def cic(xs, r=R, n=N, m=M, win=WIN, wout=WOUT, poda=None, b=None):
    """Salidas del CIC para la secuencia xs (enteros de win bits), con el estado a cero al empezar.
    poda: lista de 2N+1 bits descartados (Hogenauer): N integradores, N peines y la salida; None = sin poda."""
    b = bits(r, n, m, win) if b is None else b
    poda = poda or [0] * (2 * n) + [b - wout]
    msk = [~((1 << p) - 1) for p in poda]
    ig = [0] * n
    dl = [[0] * m for _ in range(n)]
    cnt, ys = 0, []
    for x in xs:
        nuevo = [envuelve(ig[0] + (x & msk[0]), b)]
        nuevo += [envuelve(ig[j] + (ig[j - 1] & msk[j]), b) for j in range(1, n)]
        ig = nuevo
        cnt += 1
        if cnt == r:
            cnt = 0
            u = ig[n - 1]
            for k in range(n):
                u &= msk[n + k]
                v = envuelve(u - dl[k][-1], b)
                dl[k] = [u] + dl[k][:-1]
                u = v
            ys.append(u >> poda[2 * n])        # >> de Python: aritmético, como >>> del HDL
    return ys


def cic_exacto(xs, r=R, n=N, m=M):
    """Salida exacta (enteros sin límite y sin truncar): media móvil de R·M muestras N veces, diezmada."""
    h = respuesta_impulso(r, n, m)
    y, ys = [], []
    for i in range(r - 1, len(xs), r):
        ys.append(sum(int(h[k]) * xs[i - k] for k in range(len(h)) if i - k >= 0))
    return ys


def respuesta_impulso(r=R, n=N, m=M):
    """h[k] del CIC a la tasa de entrada: la caja de R·M unos convolucionada N veces consigo misma."""
    caja = [1] * (r * m)
    h = [1]
    for _ in range(n):
        h = [sum(h[i] * caja[k - i] for i in range(len(h)) if 0 <= k - i < len(caja))
             for k in range(len(h) + len(caja) - 1)]
    return h


def ganancia(r=R, n=N, m=M):
    return (r * m) ** n


def respuesta(f, r=R, n=N, m=M):
    """|H(f)|/G, con f en ciclos por muestra de la entrada (escalar o lista)."""
    import numpy as np
    f = np.asarray(f, dtype=float)
    num = np.sin(np.pi * r * m * f)
    den = r * m * np.sin(np.pi * f)
    with np.errstate(invalid="ignore", divide="ignore"):
        q = np.where(np.abs(den) < 1e-15, 1.0, num / np.where(den == 0, 1, den))
    return np.abs(q) ** n


def _poli(p, q):
    out = [0] * (len(p) + len(q) - 1)
    for i, a in enumerate(p):
        if a:
            for k, b_ in enumerate(q):
                out[i + k] += a * b_
    return out


def f2_etapa(j, r=R, n=N, m=M):
    """F_j²: suma de cuadrados de la respuesta desde la entrada de la etapa j (1…2N) hasta la salida,
    vista a la tasa de entrada (Hogenauer, 1981). Integradores j ≤ N; peines j > N."""
    rm = r * m
    if j <= n:
        h = [1]
        for _ in range(n - j + 1):
            h = _poli(h, [1] * rm)
        for _ in range(j - 1):
            h = _poli(h, [1] + [0] * (rm - 1) + [-1])
    else:
        h = [math.comb(2 * n + 1 - j, k) for k in range(2 * n + 2 - j)]
    return sum(v * v for v in h)


def poda_hogenauer(r=R, n=N, m=M, win=WIN, wout=WOUT):
    """Bits descartables en cada etapa: B_j = floor(−log2 F_j + log2 σ_T + ½·log2(6/N)), con
    σ_T² = 2^(2·B_{2N+1})/12 el ruido del truncamiento de salida. Devuelve 2N+1 enteros ≥ 0."""
    b = bits(r, n, m, win)
    bsal = b - wout
    log_st = bsal - 0.5 * math.log2(12)
    poda = []
    for j in range(1, 2 * n + 1):
        bj = math.floor(-0.5 * math.log2(f2_etapa(j, r, n, m)) + log_st + 0.5 * math.log2(6 / n))
        poda.append(max(0, bj))
    return poda + [bsal]


def varianza_teorica(poda, r=R, n=N, m=M):
    """Varianza del error de la salida, en LSB de salida², que predice el modelo de ruido de Hogenauer."""
    bsal = poda[-1]
    v = sum(f2_etapa(j + 1, r, n, m) * 2 ** (2 * p) / 12 for j, p in enumerate(poda[:-1]) if p)
    return v / 2 ** (2 * bsal) + 1 / 12


if __name__ == "__main__":
    a = [int(v) for v in sys.argv[1:6]] or [R, N, M, WIN, WOUT]
    print("B =", bits(*a[:4]), " poda de Hogenauer:", poda_hogenauer(*a))
