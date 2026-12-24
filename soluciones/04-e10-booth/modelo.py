"""Modelo del multiplicador de Booth de base 4 de la solución 10."""
W = 16
CICLOS = W // 2          # flancos desde que se lee inicio hasta listo


def digitos(b, w=W):
    """Dígitos de Booth de base 4 (del menos significativo al más): b = Σ d_i · 4^i."""
    b &= (1 << w) - 1
    ext = b << 1
    ds = []
    for i in range(w // 2):
        t = (ext >> (2 * i)) & 7
        ds.append(-2 * (t >> 2) + ((t >> 1) & 1) + (t & 1))
    return ds


def producto(a, b, w=W):
    assert sum(d * 4 ** i for i, d in enumerate(digitos(b, w))) == b
    return a * b
