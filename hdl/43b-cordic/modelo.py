"""Modelo de referencia del CORDIC en modo rotación.

Bit a bit igual que rtl/cordic.v y rtl/cordic.vhd. Enteros de Python: x, y
con signo; z es un ángulo binario de W bits (2^W = una vuelta). Por dentro,
x e y llevan 2 bits de crecimiento y G de guarda, y z lleva G de guarda.
`python modelo.py` regenera las tablas de arcotangentes del HDL
(rtl/cordic_atan.vh y rtl/cordic_atan_pkg.vhd) con 32 bits.
"""
import math
from pathlib import Path

W, ITER, G = 16, 16, 4     # valores por defecto del diseño
ITER_MAX = 32


def atan32():
    """atan(2^-i) en unidades de 2π/2^32, redondeada, i = 0 … 31."""
    return [round(math.atan(2.0 ** -i) * 2 ** 32 / (2 * math.pi))
            for i in range(ITER_MAX)]


def atan_w(i, w):
    """atan(2^-i) en unidades de 2π/2^w: la de 32 bits redondeada a w."""
    return (atan32()[i] + (1 << (31 - w))) >> (32 - w)


def latencia(iter_=ITER):
    return iter_ + 2        # prerrotación + ITER etapas + redondeo


def ganancia(iter_=ITER):
    """G_n = ∏ √(1 + 2^-2i): lo que crece el vector; K = 1/G_n."""
    return math.prod(math.sqrt(1 + 2.0 ** (-2 * i)) for i in range(iter_))


def cordic(x, y, z, w=W, iter_=ITER, g=G):
    """Gira (x, y) el ángulo z; devuelve x, y (w+2 bits) y el z residual."""
    zw = w + g
    m = 1 << zw
    x, y, z = x << g, y << g, (z << g) & (m - 1)
    if ((z >> (zw - 1)) ^ (z >> (zw - 2))) & 1:   # |z| ≥ π/2: gira π
        x, y, z = -x, -y, z ^ (1 << (zw - 1))
    z = z - m if z >> (zw - 1) else z             # a entero con signo
    for i in range(iter_):
        a = atan_w(i, zw)
        if z >= 0:                                # antihorario
            x, y, z = x - (y >> i), y + (x >> i), z - a
        else:                                     # horario
            x, y, z = x + (y >> i), y - (x >> i), z + a
    lim = 1 << (w + 1 + g)
    assert -lim <= x < lim and -lim <= y < lim, "desbordamiento"
    medio = 1 << (g - 1)                          # redondeo al quitar G
    return (x + medio) >> g, (y + medio) >> g, (z + medio) >> g


def entrada_k(w=W, iter_=ITER):
    """x de entrada para que la salida valga 2^(w-1) - 1: el producto por K."""
    return round(((1 << (w - 1)) - 1) / ganancia(iter_))


def seno_coseno(z, w=W, iter_=ITER, g=G):
    """(sen, cos) de amplitud 2^(w-1) - 1 con la ganancia compensada."""
    x, y, _ = cordic(entrada_k(w, iter_), 0, z, w, iter_, g)
    return y, x


def escribe_tablas():
    t = atan32()
    rtl = Path(__file__).parent / "rtl"
    v = ["// Generado por modelo.py: atan(2^-i) en unidades de 2*pi/2^32.",
         "function [31:0] atan32;", "  input integer i;", "  case (i)"]
    v += [f"    {i:2d}: atan32 = 32'd{a};" for i, a in enumerate(t)]
    v += ["    default: atan32 = 32'd0;", "  endcase", "endfunction", ""]
    (rtl / "cordic_atan.vh").write_text("\n".join(v))
    h = ["-- Generado por modelo.py: atan(2^-i) en unidades de 2*pi/2^32.",
         "package cordic_atan_pkg is",
         "  type enteros_t is array (natural range <>) of integer;",
         "  constant ATAN32 : enteros_t(0 to 31) := ("]
    h += [f"    {a}{',' if i < len(t) - 1 else ');'}" for i, a in enumerate(t)]
    h += ["end package;", ""]
    (rtl / "cordic_atan_pkg.vhd").write_text("\n".join(h))


if __name__ == "__main__":
    escribe_tablas()
