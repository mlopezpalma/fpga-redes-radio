"""Modelo de los cuatro registros de 07b: un retardo puro de d ciclos, y[n] = x[n-d]."""

RETARDO = {
    "desplaza": 3,        # no bloqueante: tres registros
    "desplaza_bloq": 1,   # bloqueante en un bloque: se queda uno
    "carrera_red": 2,     # la red que sale de la síntesis de carrera.v: dos registros
}


def retarda(x, d):
    """y[n] = x[n-d], con ceros antes del reset."""
    return [0] * d + list(x[:len(x) - d])


def retardo_medido(x, y):
    """El d que explica y a partir de x, o None si ninguno lo explica."""
    for d in range(0, 8):
        if retarda(x, d)[8:] == list(y)[8:]:
            return d
    return None
