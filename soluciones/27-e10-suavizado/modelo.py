"""Modelo del filtro de un polo con a = 1 - 2^-K (bit a bit igual que rtl/suavizado.v)."""
LATENCIA = 1


def suavizado(xs, W=16, K=4):
    """Devuelve las salidas y (enteros de W bits) para la lista xs."""
    s, ys = 0, []
    for x in xs:
        s = s + x - (s >> K)          # >> de Python es aritmético, como >>> en Verilog
        ys.append((s + (1 << (K - 1))) >> K)
    return ys
