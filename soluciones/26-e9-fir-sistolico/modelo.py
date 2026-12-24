"""Modelo del ejercicio 21.9: FIR sistólico de 21 tomas, bit a bit igual que rtl/fir_sis.v.

El cálculo es el de hdl/26a-fir/modelo.py (la forma no cambia la suma); los coeficientes, un paso bajo de
Parks-McClellan de 21 tomas con las bandas de 26a. Tras la muestra t sale y[t - N - 2]: el banco manda N + 2
ceros de más para vaciar la cadena. Uso: python modelo.py  → escribe rtl/fir_coef.hex.
"""
from pathlib import Path

N, WX, WC, FRAC, WA, WO = 21, 16, 18, 17, 34, 16
RETRASO = N + 2          # muestras que hay que mandar de más para sacar las últimas
HEX = Path(__file__).parent / "rtl" / "fir_coef.hex"


def disena(n=N, frac=FRAC):
    from scipy.signal import remez
    h = remez(n, [0, 0.1, 0.2, 0.5], [1, 0], weight=[1, 10], fs=1)
    c = [round(float(v) * (1 << frac)) for v in h]
    return [c[min(k, n - 1 - k)] for k in range(n)]


def lee_hex(ruta=HEX, wc=WC):
    c = []
    for linea in Path(ruta).read_text().split():
        v = int(linea, 16)
        c.append(v - (1 << wc) if v >> (wc - 1) else v)
    return c


COEF = lee_hex() if HEX.exists() else None


def wa_minimo(c, wx=WX):
    return wx + (sum(abs(v) for v in c) - 1).bit_length()


def fir(xs, c=None):
    c = COEF if c is None else c
    linea, ys = [0] * len(c), []
    for x in xs:
        linea = [x] + linea[:-1]
        acc = sum(a * b for a, b in zip(c, linea))
        ys.append(max(-(1 << (WO - 1)), min((1 << (WO - 1)) - 1, (acc + (1 << (FRAC - 1))) >> FRAC)))
    return ys


if __name__ == "__main__":
    c = disena()
    HEX.write_text("".join(f"{v & ((1 << WC) - 1):05x}\n" for v in c))
    print(c, "WA mínimo:", wa_minimo(c))
