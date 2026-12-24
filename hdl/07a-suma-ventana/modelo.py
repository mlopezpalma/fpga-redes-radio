"""Modelo de referencia de la suma de ventana (bit a bit igual que el RTL)."""


def bits_suma(W, N):
    """Bits de la salida: W + ⌈log2 N⌉; con ellos la suma no desborda nunca."""
    return W + (N - 1).bit_length()


def latencia(N, ARQ):
    """Registros entre la entrada de x (ent_val) y la salida de su suma (sal_val)."""
    return 2 + ((N - 1).bit_length() if ARQ == 2 else 0)


def suma_ventana(muestras, N=8):
    """Una suma por muestra válida: y[n] = x[n] + ... + x[n-N+1]; ceros antes."""
    ventana = [0] * N
    salida = []
    for x in muestras:
        ventana = [x] + ventana[:-1]
        salida.append(sum(ventana))
    return salida

