"""Modelo de referencia del FIR polifásico diezmador de 29b (bit a bit igual que rtl/poli_dec.v).

y[m] = sat_WO((sum_n c[n]·x[m·D + D − 1 − n] + 2^(FRAC−1)) >> FRAC): la salida D−1, 2D−1, … del FIR de N tomas
a la tasa de entrada, con el mismo formato que el FIR de 26a (x de WX bits, c en Q1.FRAC, redondeo y saturación).
El hardware la calcula con K = N/D multiplicadores, uno por subfiltro de la descomposición polifásica.
Los coeficientes por defecto son el compensador del CIC de 29a (R = 16, N = 4, M = 1): 1/|H_CIC| en la banda
de paso hasta 0,2·fs y cero desde 0,3·fs, por mínimos cuadrados ponderados.
Uso: python modelo.py  → escribe rtl/poli_coef.hex.
"""
import importlib.util
from pathlib import Path

N = 40          # tomas
D = 2           # factor de diezmado
K = N // D      # multiplicadores (tomas de cada subfiltro)
WX = 16         # bits de la entrada
WC = 18         # bits de los coeficientes
FRAC = 17       # bits fraccionarios (Q1.17)
WA = 35         # bits de las sumas (wa_minimo de los coeficientes)
WO = 16         # bits de la salida
LATENCIA = 4    # flancos desde la última muestra del bloque hasta y_val
CIC = {"r": 16, "n": 4, "m": 1}
BANDAS = (0.2, 0.3)     # fin de la banda de paso e inicio de la eliminada, en ciclos por muestra de entrada
PESO = 30               # peso de la banda eliminada
HEX = Path(__file__).parent / "rtl" / "poli_coef.hex"


def _cic():
    ruta = Path(__file__).resolve().parents[1] / "29a-cic" / "modelo.py"
    spec = importlib.util.spec_from_file_location("modelo_29a", ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def objetivo(f, cic=CIC):
    """Respuesta deseada a la salida del CIC (f en ciclos por muestra de la tasa fs/R): 1/|H_CIC|."""
    import numpy as np
    return 1 / _cic().respuesta(np.asarray(f) / cic["r"], cic["r"], cic["n"], cic["m"])


def disena_real(n=N, bandas=BANDAS, peso=PESO, cic=CIC):
    """Coeficientes reales simétricos por mínimos cuadrados ponderados en una rejilla densa."""
    import numpy as np
    f = np.linspace(0, 0.5, 4000)
    pb, sb = f <= bandas[0], f >= bandas[1]
    d = np.where(pb, objetivo(np.where(pb, f, 0), cic), 0)
    w = np.where(pb, 1.0, np.where(sb, float(peso), 0.0))
    a = np.cos(2 * np.pi * np.outer(f, np.arange(n) - (n - 1) / 2))
    h = np.linalg.lstsq(a * np.sqrt(w)[:, None], d * np.sqrt(w), rcond=None)[0]
    return h


def disena(n=N, wc=WC, frac=FRAC, **kw):
    h = disena_real(n, **kw)
    c = [round(float(v) * (1 << frac)) for v in h]
    c = [c[min(k, n - 1 - k)] for k in range(n)]
    assert max(abs(v) for v in c) < 1 << (wc - 1)
    return c


def escribe_hex(c, wc=WC, ruta=HEX):
    digitos = (wc + 3) // 4
    ruta.write_text("".join(f"{v & ((1 << wc) - 1):0{digitos}x}\n" for v in c))


def lee_hex(ruta=HEX, wc=WC):
    c = []
    for linea in Path(ruta).read_text().split():
        v = int(linea, 16)
        c.append(v - (1 << wc) if v >> (wc - 1) else v)
    return c


COEF = lee_hex() if HEX.exists() else None


def wa_minimo(c, wx=WX):
    l1 = sum(abs(v) for v in c)
    return wx + (l1 - 1).bit_length()


def satura(v, bits=WO):
    hi, lo = (1 << (bits - 1)) - 1, -(1 << (bits - 1))
    return max(lo, min(hi, v))


def redondea(acc, frac=FRAC, wo=WO):
    return satura((acc + (1 << (frac - 1))) >> frac, wo)


def poli(xs, c=None, d=D, frac=FRAC, wo=WO):
    """Salidas para xs (enteros): una por cada bloque completo de d muestras, estado inicial nulo."""
    c = COEF if c is None else c
    ys = []
    for m in range(len(xs) // d):
        i = m * d + d - 1
        acc = sum(c[n] * xs[i - n] for n in range(len(c)) if i - n >= 0)
        ys.append(redondea(acc, frac, wo))
    return ys


def poli_por_fases(xs, c=None, d=D, frac=FRAC, wo=WO):
    """Lo mismo con los d subfiltros E_p[k] = c[k·d + p]: cada uno filtra su fase de la entrada a la tasa baja."""
    c = COEF if c is None else c
    k_tomas = len(c) // d
    nb = len(xs) // d
    fases = [[xs[b * d + d - 1 - p] for b in range(nb)] for p in range(d)]   # x_p[b] = x[b·d + d−1−p]
    ys = []
    for b in range(nb):
        acc = 0
        for p in range(d):
            acc += sum(c[k * d + p] * fases[p][b - k] for k in range(k_tomas) if b - k >= 0)
        ys.append(redondea(acc, frac, wo))
    return ys


if __name__ == "__main__":
    c = disena()
    escribe_hex(c)
    print("coeficientes:", c)
    print("suma:", sum(c), "L1:", sum(abs(v) for v in c), "WA mínimo:", wa_minimo(c))
