"""Modelo del PWM de 25-e9: y[n] tras cada flanco, bit a bit igual que rtl/pwm.v."""


def pwm(x, W=8):
    """x: entrada en cada ciclo (con signo). Devuelve y leído tras cada flanco de subida."""
    m = (1 << W) - 1
    c = d = 0
    y = []
    for xn in x:
        y_nuevo = 1 if c < d else 0
        d_nuevo = ((int(xn) + (1 << (W - 1))) & m) if c == 0 else d
        c, d = (c + 1) & m, d_nuevo
        y.append(y_nuevo)
    return y
