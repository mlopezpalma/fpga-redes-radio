"""Modelo bit a bit de 53a-mlp-mnist: red densa 784-32-10 en enteros (igual que rtl/mlp.v y .vhd).

    x  : píxel sin signo de 8 bits (0 a 255)
    a1 = b1 + Σ_i W1[j,i]·x[i]          W1 con signo de 8 bits; b1 ya lleva + 2^(S1-1)
    h  = min(max(a1 >> S1, 0), 255)     ReLU, requantización por desplazamiento y saturación
    z  = b2 + Σ_j W2[k,j]·h[j]          W2 con signo de 8 bits
    clase = el primer k con el z mayor  (argmax; en un empate gana el índice menor)
Los >> son aritméticos. Los pesos están en rtl/*.hex empaquetados de P en P neuronas por
palabra (la neurona p·P + k en el byte k) y S1 en rtl/red.vh; los escribe entrena.py.
"""
import re
from pathlib import Path

import numpy as np

RTL = Path(__file__).resolve().parent / "rtl"
N0, N1, N2 = 784, 32, 10          # entradas, neuronas ocultas, salidas
P = 8                             # MAC en paralelo (neuronas por pasada)
BACC = 32                         # bits del acumulador y de los sesgos


def pasadas(n, p=P):
    return -(-n // p)


# ---------------------------------------------------------------- la red en enteros
def red(X, W1, b1, S1, W2, b2, ba=8):
    """Inferencia en enteros de un lote X (n, N0). Devuelve (clase, punt, z, h)."""
    X = np.asarray(X, np.int64)
    a1 = X @ np.asarray(W1, np.int64).T + np.asarray(b1, np.int64)
    h = np.clip(a1 >> S1, 0, (1 << ba) - 1)
    z = h @ np.asarray(W2, np.int64).T + np.asarray(b2, np.int64)
    clase = np.argmax(z, axis=1)
    return clase, z[np.arange(len(z)), clase], z, h


def inferencia(X, rtl=RTL, p=P):
    """La red de rtl/: (clase, punt, z, h) de cada imagen."""
    return red(X, *cargar_pesos(rtl, p))


# ---------------------------------------------------------------- ficheros .hex
def _palabras(W, p):
    """W (m, n) con signo → lista de palabras de p bytes: pasada a pasada, entrada a entrada."""
    m, n = W.shape
    pal = []
    for q in range(pasadas(m, p)):
        for i in range(n):
            v = 0
            for k in range(p):
                j = q * p + k
                v |= (int(W[j, i]) & 0xFF if j < m else 0) << (8 * k)
            pal.append(v)
    return pal


def _desempaqueta(pal, m, n, p):
    W = np.zeros((m, n), np.int64)
    for q in range(pasadas(m, p)):
        for i in range(n):
            v = pal[q * n + i]
            for k in range(p):
                j = q * p + k
                if j < m:
                    b = (v >> (8 * k)) & 0xFF
                    W[j, i] = b - 256 if b > 127 else b
    return W


def _sesgos(b, p):
    b = list(int(v) for v in b) + [0] * (pasadas(len(b), p) * p - len(b))
    return [v & ((1 << BACC) - 1) for v in b]


def escribe(W1, b1, S1, W2, b2, rtl=RTL, p=P):
    """Escribe w1.hex, b1.hex, w2.hex, b2.hex, red.vh y red_pkg.vhd (las mismas cifras)."""
    rtl.mkdir(exist_ok=True)
    tablas = {"w1": (_palabras(np.asarray(W1), p), 2 * p), "w2": (_palabras(np.asarray(W2), p), 2 * p),
              "b1": (_sesgos(b1, p), BACC // 4), "b2": (_sesgos(b2, p), BACC // 4)}
    for nombre, (vals, cifras) in tablas.items():
        (rtl / f"{nombre}.hex").write_text("".join(f"{v:0{cifras}x}\n" for v in vals))
    (rtl / "red.vh").write_text(f"// lo escribe entrena.py\nlocalparam S1 = {S1};\n")
    lin = ["-- Pesos de 53a-mlp-mnist (lo escribe entrena.py; las mismas cifras que rtl/*.hex)",
           "library ieee;", "use ieee.std_logic_1164.all;", "", "package red_pkg is",
           f"  constant S1 : natural := {S1};",
           f"  type tabla_w is array (natural range <>) of std_logic_vector({8 * p - 1} downto 0);",
           f"  type tabla_b is array (natural range <>) of std_logic_vector({BACC - 1} downto 0);"]
    for nombre, (vals, cifras) in tablas.items():
        tipo = "tabla_w" if nombre[0] == "w" else "tabla_b"
        lin.append(f"  constant {nombre.upper()} : {tipo}(0 to {len(vals) - 1}) := (")
        cuerpo = [f'x"{v:0{cifras}x}"' for v in vals]
        for k in range(0, len(cuerpo), 4):
            lin.append("    " + ", ".join(cuerpo[k:k + 4]) + ("," if k + 4 < len(cuerpo) else ");"))
    lin += ["end package;", ""]
    (rtl / "red_pkg.vhd").write_text("\n".join(lin))


def _lee(f):
    return [int(t, 16) for t in f.read_text().split()]


def cargar_pesos(rtl=RTL, p=P):
    """(W1, b1, S1, W2, b2) enteros desde rtl/."""
    S1 = int(re.search(r"S1\s*=\s*(\d+)", (rtl / "red.vh").read_text()).group(1))
    con_signo = [v - (1 << BACC) if v >> (BACC - 1) else v for v in _lee(rtl / "b1.hex")]
    b1 = np.array(con_signo[:N1], np.int64)
    con_signo = [v - (1 << BACC) if v >> (BACC - 1) else v for v in _lee(rtl / "b2.hex")]
    b2 = np.array(con_signo[:N2], np.int64)
    W1 = _desempaqueta(_lee(rtl / "w1.hex"), N1, N0, p)
    W2 = _desempaqueta(_lee(rtl / "w2.hex"), N2, N1, p)
    return W1, b1, S1, W2, b2


def palabras_imagen(x):
    """Una imagen (784 píxeles) → 98 palabras de 64 bits, el píxel 8·m + k en el byte k."""
    x = np.asarray(x, np.uint64).reshape(-1, 8)
    return [int(sum(int(v) << (8 * k) for k, v in enumerate(fila))) for fila in x]
