"""Modelo de referencia de led_respira (bit a bit igual que rtl/led_respira.v y .vhd), en enteros."""

N_PRUEBA, W_PRUEBA = 12, 4   # los del envoltorio rtl/led_respira_prueba.*


def brillo(cuenta, N, W):
    """Brillo de W bits: rampa de los bits N-2 … N-1-W, invertida en la segunda mitad."""
    rampa = (cuenta >> (N - 1 - W)) & ((1 << W) - 1)
    return (~rampa & ((1 << W) - 1)) if (cuenta >> (N - 1)) & 1 else rampa


def paso(cuenta, N, W):
    """Salidas registradas que deja el flanco cuyo estado de partida es «cuenta»."""
    parpadeo = (cuenta >> (N - 1)) & 1
    respira = int((cuenta & ((1 << W) - 1)) < brillo(cuenta, N, W))
    return parpadeo, respira


def salidas(n_ciclos, N=N_PRUEBA, W=W_PRUEBA):
    """(parpadeo, respira) tras cada uno de los n primeros flancos después del reset."""
    return [paso(k % (1 << N), N, W) for k in range(n_ciclos)]


def ciclo_de_trabajo(b, W):
    """Fracción de un periodo de PWM con el LED encendido para un brillo b."""
    return b / (1 << W)
