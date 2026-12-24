"""Modelo de referencia de horner (bit a bit igual que rtl/horner.v y rtl/horner.vhd).

y = (((c4·x + c3)·x + c2)·x + c1)·x + c0 en coma fija: cada producto se desplaza F bits a la derecha
(truncamiento hacia −∞, el >>> del hardware) y se queda con W bits en complemento a dos, igual que la suma.
"""
W, F = 16, 15
ETAPAS_DEF = 4


def latencia(etapas=ETAPAS_DEF):
    """Ciclos de val_ent a val_sal: el registro de entrada y uno por segmento."""
    return etapas + 1


def envuelve(v, w=W):
    """Los w bits bajos de v leídos en complemento a dos (lo que hace un bus de w bits)."""
    v &= (1 << w) - 1
    return v - (1 << w) if v >> (w - 1) else v


def horner(x, c, w=W, f=F):
    """c = (c0, c1, c2, c3, c4) enteros con signo de w bits; x entero con signo de w bits."""
    a = c[4]
    for ck in (c[3], c[2], c[1], c[0]):
        a = envuelve((a * x >> f) + ck, w)
    return a


def a_q(v, f=F, w=W):
    """Real → entero Qx.f redondeado y saturado a w bits."""
    return max(-(1 << (w - 1)), min((1 << (w - 1)) - 1, round(v * (1 << f))))
