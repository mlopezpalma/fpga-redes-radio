"""Modelo de referencia del producto en coma fija (bit a bit igual que rtl/coma_fija.v y .vhd).

Solo enteros de Python: a, b e y son los enteros con signo que llevan los bits (valor real = entero · 2^-F).
"""
LATENCIA = 3                       # ciclos de val_ent a val_sal
TRUNCAR, ARRIBA, CONVERGENTE, LEJOS = 0, 1, 2, 3
DEFECTO = dict(WA=16, FA=15, WB=16, FB=15, WO=16, FO=15)


def redondea(p, k, modo):
    """Quita k bits a p: suma un desvío y desplaza (>> es aritmético)."""
    if k == 0:
        return p
    medio = 1 << (k - 1)
    desv = [0, medio, medio - 1 + ((p >> k) & 1), medio - (1 if p < 0 else 0)][modo]
    return (p + desv) >> k


def ajusta(s, wo, sat):
    """(y, desbordado): satura o da la vuelta a wo bits."""
    lo, hi = -(1 << (wo - 1)), (1 << (wo - 1)) - 1
    if lo <= s <= hi:
        return s, False
    if sat:
        return (hi if s > 0 else lo), True
    return ((s - lo) % (1 << wo)) + lo, True


def multiplica(a, b, modo, sat, WA=16, FA=15, WB=16, FB=15, WO=16, FO=15):
    """Producto de a (Q·.FA) por b (Q·.FB) con salida de WO bits y FO fraccionarios: (y, desb)."""
    k = FA + FB - FO
    return ajusta(redondea(a * b, k, modo), WO, sat)


def a_real(x, f):
    return x / (1 << f)
