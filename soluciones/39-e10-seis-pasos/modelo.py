"""Modelo de 39-e10-seis-pasos.

La tabla no se teclea: sale de la física. Para cada sector de 60° se toma
el centro del sector, se calculan las tres fem senoidales y se conecta a
+V_dc la fase de fem más alta y a masa la de fem más baja (par positivo).
Los Hall se colocan con sus flancos en 30°, 90°, … (Ha = 1 en (30°, 210°)).
"""
import math

DESFASE = (0, 120, 240)               # fases a, b, c (grados eléctricos)


def hall(theta_grados):
    """(Ha, Hb, Hc) para el ángulo eléctrico dado."""
    return tuple(int(30 <= (theta_grados - d) % 360 < 210) for d in DESFASE)


def tabla():
    """código Hall → (fase alta, fase baja), índices 0 = a, 1 = b, 2 = c."""
    t = {}
    for s in range(6):
        centro = 60 + 60 * s
        e = [math.sin(math.radians(centro - d)) for d in DESFASE]
        h = hall(centro)
        t[h[0] * 4 + h[1] * 2 + h[2]] = (e.index(max(e)), e.index(min(e)))
    return t


TABLA = tabla()


def puertas(codigo, sentido, pwm):
    """{ah, al, bh, bl, ch, cl} como entero de 6 bits, y error."""
    if codigo not in TABLA:
        return 0, 1
    alta, baja = TABLA[codigo]
    if sentido:
        alta, baja = baja, alta
    bits = [0] * 6
    bits[2 * alta] = pwm
    bits[2 * baja + 1] = 1
    return int("".join(map(str, bits)), 2), 0


def secuencia(entradas):
    """Salida registrada ciclo a ciclo: el Hall pasa por un registro más."""
    h1, out = 0, []
    for codigo, sentido, pwm in entradas:
        p, e = puertas(h1, sentido, pwm)
        out.append((p, e))
        h1 = codigo
    return out
