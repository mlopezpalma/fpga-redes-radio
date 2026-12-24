"""Modelo de referencia del NCO con dither de fase (bit a bit igual que rtl/nco_dither.v).

Igual que 43a-nco, pero antes de truncar la fase a P bits se le suman D bits de un LFSR de 32 bits:
el error de truncación deja de ser periódico y sus espurios se convierten en ruido.
"""
import numpy as np

LATENCIA = 5          # una etapa más que 43a: la suma del dither
POLINOMIO = 0x80200003   # LFSR de Galois de 32 bits: x^32 + x^22 + x^2 + x + 1
SEMILLA = 1


def tabla_cuarto(P=12, A=16):
    """Un cuarto de onda con desplazamiento de media muestra: sen(π/2·(k+½)/2^(P-2))."""
    m = 1 << (P - 2)
    k = np.arange(m)
    return np.round((2 ** (A - 1) - 1) * np.sin(np.pi / 2 * (k + 0.5) / m)).astype(np.int64)


def lfsr(n, semilla=SEMILLA):
    """Los n estados del LFSR que siguen a la semilla (el primero es el siguiente a la semilla)."""
    s, out = semilla, np.empty(n, dtype=np.int64)
    for k in range(n):
        s = (s >> 1) ^ (POLINOMIO if s & 1 else 0)
        out[k] = s
    return out


def indices(fcw, n, N=32, P=12, D=20, dither=True):
    """Fase truncada a P bits de las n primeras salidas tras el reset (D = 0 o dither=False: sin dither)."""
    fase = (np.arange(1, n + 1, dtype=object) * fcw) % (1 << N)
    if dither and D:
        fase = (fase + (lfsr(n) & ((1 << D) - 1)).astype(object)) % (1 << N)
    return np.array([int(f) >> (N - P) for f in fase], dtype=np.int64)


def nco(fcw, n, N=32, P=12, A=16, D=20, dither=True):
    """(seno, coseno) de las n primeras salidas tras el reset."""
    t = tabla_cuarto(P, A)
    m = P - 2
    ps = indices(fcw, n, N, P, D, dither)

    def una(p):
        cuad, idx = p >> m, p & ((1 << m) - 1)
        if cuad & 1:
            idx = (1 << m) - 1 - idx
        v = int(t[idx])
        return -v if cuad & 2 else v
    s = np.array([una(p) for p in ps])
    c = np.array([una((p + (1 << m)) % (1 << P)) for p in ps])
    return s, c


if __name__ == "__main__":
    from pathlib import Path
    t = tabla_cuarto()
    (Path(__file__).parent / "rtl" / "tabla_cuarto.hex").write_text("".join(f"{v:04x}\n" for v in t))
