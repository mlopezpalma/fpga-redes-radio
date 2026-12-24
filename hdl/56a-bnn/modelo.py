"""Modelo bit a bit de 56a-bnn: red binaria 784-N1-10 con XNOR, popcount y umbral.

Codificación: el bit 1 vale +1 y el 0 vale −1.
    x[i]  = píxel[i] ≥ 128               (el bit 7 del píxel de 8 bits)
    pc[j] = Σ_i XNOR(x[i], W1[j,i])       (cuántos coinciden, de 0 a N0)
    h[j]  = pc[j] ≥ T[j]                  (la BN y el signo, plegados en un umbral entero)
    z[k]  = Σ_j XNOR(h[j], W2[k,j])       (de 0 a N1)
    clase = el primer k con el z mayor    (argmax; en un empate gana el índice menor)
El hardware lee S bits de entrada por ciclo en P neuronas a la vez: palabras de P·S bits
en rtl/w.hex (la neurona q·P + k en los bits [S·k + S − 1 : S·k]) y umbrales en rtl/t.hex.
"""
from pathlib import Path

import numpy as np

RTL = Path(__file__).resolve().parent / "rtl"
N0, N1, N2 = 784, 128, 10      # entradas, neuronas ocultas, salidas
S, P = 16, 8                   # bits por neurona y ciclo; neuronas en paralelo
BT = 10                        # bits de los umbrales y de los contadores (N0 + 1 ≤ 2^BT)
Q1, Q2 = -(-N1 // P), -(-N2 // P)        # pasadas de cada capa
C1, C2 = -(-N0 // S), -(-N1 // S)        # trozos de S bits de cada capa


def ciclos(n1=N1, p=P, s=S):
    """Ciclos de una imagen tras recibirla: capa 1, capa 2, vaciados y argmax (como rtl/bnn.v)."""
    q1, q2, c1, c2 = -(-n1 // p), -(-N2 // p), -(-N0 // s), -(-n1 // s)
    return q1 * c1 + q2 * c2 + 2 * 3 + N2 + 1


# ---------------------------------------------------------------- plegado de la BN
def pliega(W1, g, be, mu, sd, W2):
    """Pesos ±1 (reales) y BN → (W1 bits, T, W2 bits) enteros.

    a = 2·pc − n;  y = g·(a − μ)/σ + β ≥ 0  ⇔  a ≥ τ = μ − β·σ/g  (g > 0)
    g < 0: se niega la fila (pc → n − pc) y τ → −τ.  g = 0: h = [β ≥ 0] constante.
    """
    W1 = np.asarray(W1, float).copy()
    n = W1.shape[1]
    T = np.zeros(W1.shape[0], np.int64)
    for j in range(W1.shape[0]):
        if g[j] == 0:
            T[j] = 0 if be[j] >= 0 else n + 1
            continue
        tau = mu[j] - be[j] * sd[j] / g[j]
        if g[j] < 0:
            W1[j] = -W1[j]
            tau = -tau
        T[j] = int(np.clip(np.ceil((n + tau) / 2), 0, n + 1))
    return (W1 > 0).astype(np.uint8), T, (np.asarray(W2) > 0).astype(np.uint8)


# ---------------------------------------------------------------- la red en enteros
def coincidencias(B, W):
    """popcount(XNOR): B (m, n) y W (k, n) de bits → (m, k) enteros."""
    B, W = np.asarray(B, np.int64), np.asarray(W, np.int64)
    return B @ W.T + (1 - B) @ (1 - W).T


def red(X8, W1, T, W2):
    """Inferencia de un lote de píxeles de 8 bits X8 (m, N0). Devuelve (clase, punt, z, h)."""
    x = (np.asarray(X8) >= 128).astype(np.int64)
    pc = coincidencias(x, W1)
    h = (pc >= np.asarray(T)[None, :]).astype(np.int64)
    z = coincidencias(h, W2)
    clase = np.argmax(z, axis=1)
    return clase, z[np.arange(len(z)), clase], z, h


def inferencia(X8, rtl=RTL):
    return red(X8, *cargar(rtl))


# ---------------------------------------------------------------- ficheros
def _palabras(W, n, q, c):
    """Bits W (m, n) → q·c palabras de P·S bits: pasada a pasada, trozo a trozo."""
    m = W.shape[0]
    pal = []
    for qq in range(q):
        for cc in range(c):
            v = 0
            for k in range(P):
                j = qq * P + k
                for b in range(S):
                    i = cc * S + b
                    if j < m and i < n and W[j, i]:
                        v |= 1 << (S * k + b)
            pal.append(v)
    return pal


def _umbrales(T):
    pal = []
    for qq in range(Q1):
        v = 0
        for k in range(P):
            v |= int(T[qq * P + k]) << (BT * k)
        pal.append(v)
    return pal


def escribe(W1, T, W2, rtl=RTL):
    """rtl/w.hex (capa 1 y luego capa 2), rtl/t.hex y rtl/red_pkg.vhd (las mismas cifras)."""
    rtl.mkdir(exist_ok=True)
    w = _palabras(W1, N0, Q1, C1) + _palabras(W2, N1, Q2, C2)
    t = _umbrales(T)
    cw, ct = P * S // 4, -(-P * BT // 4)
    (rtl / "w.hex").write_text("".join(f"{v:0{cw}x}\n" for v in w))
    (rtl / "t.hex").write_text("".join(f"{v:0{ct}x}\n" for v in t))
    lin = ["-- Pesos y umbrales de 56a-bnn (lo escribe entrena.py; las mismas cifras que rtl/*.hex)",
           "library ieee;", "use ieee.std_logic_1164.all;", "", "package red_pkg is",
           f"  type tabla_w is array (natural range <>) of std_logic_vector({P * S - 1} downto 0);",
           f"  type tabla_t is array (natural range <>) of std_logic_vector({P * BT - 1} downto 0);"]
    for nombre, tipo, vals, bits in (("W", "tabla_w", w, P * S), ("T", "tabla_t", t, P * BT)):
        lin.append(f"  constant {nombre} : {tipo}(0 to {len(vals) - 1}) := (")
        cuerpo = [f'"{v:0{bits}b}"' if bits % 4 else f'x"{v:0{bits // 4}x}"' for v in vals]
        for k in range(0, len(cuerpo), 2):
            lin.append("    " + ", ".join(cuerpo[k:k + 2]) + ("," if k + 2 < len(cuerpo) else ");"))
    lin += ["end package;", ""]
    (rtl / "red_pkg.vhd").write_text("\n".join(lin))


def cargar(rtl=RTL):
    """(W1, T, W2) desde rtl/w.hex y rtl/t.hex."""
    w = [int(t, 16) for t in (rtl / "w.hex").read_text().split()]
    t = [int(v, 16) for v in (rtl / "t.hex").read_text().split()]
    W1, W2 = np.zeros((N1, N0), np.uint8), np.zeros((N2, N1), np.uint8)
    for W, base, q, c, n in ((W1, 0, Q1, C1, N0), (W2, Q1 * C1, Q2, C2, N1)):
        for qq in range(q):
            for cc in range(c):
                v = w[base + qq * c + cc]
                for k in range(P):
                    j = qq * P + k
                    if j >= W.shape[0]:
                        continue
                    for b in range(S):
                        i = cc * S + b
                        if i < n:
                            W[j, i] = (v >> (S * k + b)) & 1
    T = np.array([(t[j // P] >> (BT * (j % P))) & ((1 << BT) - 1) for j in range(N1)], np.int64)
    return W1, T, W2


def palabras_imagen(x):
    """Una imagen (784 píxeles) → 98 palabras de 64 bits, el píxel 8·m + k en el byte k (como 53a)."""
    x = np.asarray(x, np.uint64).reshape(-1, 8)
    return [int(sum(int(v) << (8 * k) for k, v in enumerate(fila))) for fila in x]
