"""Modelo bit a bit de 59b-palabras: la red densa de 53a (rtl/mlp.v, sin copiarla) con N0 = 384, N1 = 32
y N2 = 6, sobre el espectrograma de 59a (24 tramas × 16 bandas de 8 bits, la trama t en las entradas
16·t … 16·t + 15). Las cuentas son las de hdl/53a-mlp-mnist/modelo.py (se importa); aquí solo cambian
las dimensiones y la carpeta de los pesos (rtl/*.hex de este diseño, con el mismo S1 = 12 de 53a).
"""
import importlib.util
import re
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
AQUI = Path(__file__).resolve().parent
RTL = AQUI / "rtl"
_spec = importlib.util.spec_from_file_location("modelo_53a", AQUI.parent / "53a-mlp-mnist" / "modelo.py")
M48 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M48)

N0, N1, N2, P = 384, 32, 6, 8
S1 = 12                      # el de 53a: el mismo red.vh
BACC = M48.BACC


def red(X, W1, b1, S1, W2, b2):
    return M48.red(X, W1, b1, S1, W2, b2)


def escribe(W1, b1, W2, b2, rtl=RTL):
    tablas = {"w1": (M48._palabras(np.asarray(W1), P), 2 * P), "w2": (M48._palabras(np.asarray(W2), P), 2 * P),
              "b1": (M48._sesgos(b1, P), BACC // 4), "b2": (M48._sesgos(b2, P), BACC // 4)}
    for nombre, (vals, cifras) in tablas.items():
        (rtl / f"{nombre}.hex").write_text("".join(f"{v:0{cifras}x}\n" for v in vals))
    (rtl / "red.vh").write_text(f"// lo escribe entrena.py (el mismo S1 que 53a)\nlocalparam S1 = {S1};\n")


def cargar_pesos(rtl=RTL):
    s1 = int(re.search(r"S1\s*=\s*(\d+)", (rtl / "red.vh").read_text()).group(1))
    lee = M48._lee

    def con_signo(f, n):
        return np.array([v - (1 << BACC) if v >> (BACC - 1) else v for v in lee(rtl / f)][:n], np.int64)
    W1 = M48._desempaqueta(lee(rtl / "w1.hex"), N1, N0, P)
    W2 = M48._desempaqueta(lee(rtl / "w2.hex"), N2, N1, P)
    return W1, con_signo("b1.hex", N1), s1, W2, con_signo("b2.hex", N2)


def inferencia(X, rtl=RTL):
    """(clase, punt, z, h) de cada espectrograma aplanado (n, 384)."""
    return red(X, *cargar_pesos(rtl))


def palabras(x):
    """384 bytes → 48 palabras de 64 bits, la entrada 8·m + k en el byte k (la entrada de 53a)."""
    x = np.asarray(x, np.uint64).reshape(-1, 8)
    return [int(sum(int(v) << (8 * k) for k, v in enumerate(fila))) for fila in x]
