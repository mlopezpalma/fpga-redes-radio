"""Modelo de referencia del FIR de 26a (bit a bit igual que rtl/fir_ts.v y rtl/fir_ts.vhd).

y[n] = sat_WO((sum_k c[k]·x[n-k] + 2^(FRAC-1)) >> FRAC), con x de WX bits, c de WC bits (Q1.FRAC),
estado inicial nulo y sumas de WA bits que dan la vuelta (el resultado final cabe: cota L1).
Los coeficientes por defecto: paso bajo de Parks-McClellan de 41 tomas, paso hasta 0,1·fs, banda
eliminada desde 0,2·fs, peso 10 en la banda eliminada. Uso: python modelo.py  → escribe rtl/fir_coef.hex.
"""
from pathlib import Path

N = 41          # tomas
WX = 16         # bits de la entrada
WC = 18         # bits de los coeficientes
FRAC = 17       # bits fraccionarios de los coeficientes (Q1.17)
WA = 34         # bits de las sumas parciales (wa_minimo de los coeficientes)
WO = 16         # bits de la salida
LATENCIA = 4    # flancos desde que se acepta x hasta que sale y
ESPEC = {"bandas": [0, 0.1, 0.2, 0.5], "deseado": [1, 0], "peso": [1, 10]}
HEX = Path(__file__).parent / "rtl" / "fir_coef.hex"


def disena(n=N, wc=WC, frac=FRAC, espec=ESPEC):
    """Coeficientes enteros con Parks-McClellan (scipy) redondeados a Q1.frac y simétricos a la fuerza."""
    from scipy.signal import remez
    h = remez(n, espec["bandas"], espec["deseado"], weight=espec["peso"], fs=1)
    c = [round(float(v) * (1 << frac)) for v in h]
    c = [c[min(k, n - 1 - k)] for k in range(n)]      # el redondeo no debe romper la simetría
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
    """Bits de las sumas parciales: |y| ≤ 2^(wx-1)·sum|c| < 2^(WA-1)."""
    l1 = sum(abs(v) for v in c)
    return wx + (l1 - 1).bit_length()


def satura(v, bits=WO):
    hi, lo = (1 << (bits - 1)) - 1, -(1 << (bits - 1))
    return max(lo, min(hi, v))


def fir(xs, c=None, frac=FRAC, wo=WO):
    """Salidas para la secuencia xs (enteros), con la línea de retardo a cero al empezar."""
    c = COEF if c is None else c
    linea = [0] * len(c)
    ys = []
    for x in xs:
        linea = [x] + linea[:-1]
        acc = sum(a * b for a, b in zip(c, linea))
        ys.append(satura((acc + (1 << (frac - 1))) >> frac, wo))
    return ys


def peor_caso(c=None, wx=WX):
    """Entrada que lleva la salida a la cota L1: x[n-k] = ±fondo de escala con el signo de c[k]."""
    c = COEF if c is None else c
    hi, lo = (1 << (wx - 1)) - 1, -(1 << (wx - 1))
    return [lo if v < 0 else hi for v in reversed(c)]


if __name__ == "__main__":
    c = disena()
    escribe_hex(c)
    print("coeficientes:", c)
    print("suma:", sum(c), "L1:", sum(abs(v) for v in c), "WA mínimo:", wa_minimo(c))
