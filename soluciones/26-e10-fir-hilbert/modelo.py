"""Modelo del ejercicio 21.10: transformador de Hilbert de 31 tomas (antisimétrico), bit a bit igual que rtl/fir_ts.v.

Mismo cálculo que hdl/26a-fir/modelo.py; cambian los coeficientes: remez tipo «hilbert», banda de 0,05·fs a
0,45·fs, con el signo de la transformada de Hilbert (cos → sen), redondeados a Q1.17 con
c[k] = -c[N-1-k]. Uso: python modelo.py  → escribe rtl/fir_coef.hex.
"""
from pathlib import Path

N, WX, WC, FRAC, WA, WO, LATENCIA = 31, 16, 18, 17, 35, 16, 4
HEX = Path(__file__).parent / "rtl" / "fir_coef.hex"


def disena(n=N, frac=FRAC):
    from scipy.signal import remez
    h = remez(n, [0.05, 0.45], [1], type="hilbert", fs=1)
    c = [-round(float(v) * (1 << frac)) for v in h]   # scipy da −H: se cambia el signo
    return [c[k] if k <= (n - 1) // 2 else -c[n - 1 - k] for k in range(n)]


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
