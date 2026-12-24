"""Modelo de referencia de 37a-hamming: código de Hamming extendido SECDED (bit a bit igual que rtl/).

La palabra se indexa por su posición de Hamming: el bit p de la palabra está en la posición p.
La posición 0 es la paridad global; las potencias de dos (1, 2, 4…) son las paridades de Hamming
y las demás llevan los datos, en orden. Con K = 64 sale el código (72, 64) de las memorias ECC.
"""
LATENCIA = 2   # ciclos de la entrada a la salida (registro de entrada y de salida)


def bits_paridad(K):
    """El menor R con 2^R ≥ K + R + 1 (la cota de Hamming con t = 1)."""
    R = 1
    while (1 << R) < K + R + 1:
        R += 1
    return R


def posiciones(K):
    """Posición de Hamming de cada bit de dato: las que no son potencia de dos."""
    pos, p = [], 3
    while len(pos) < K:
        if p & (p - 1):
            pos.append(p)
        p += 1
    return pos


def mascara(j, N):
    """Posiciones 1..N-1 que tienen a 1 el bit j de su número: las que vigila la paridad j."""
    return sum(1 << p for p in range(1, N) if (p >> j) & 1)


def paridad(v):
    return bin(v).count("1") & 1


def codifica(dato, K=64):
    R = bits_paridad(K)
    N = K + R + 1
    x = 0
    for i, p in enumerate(posiciones(K)):
        x |= ((dato >> i) & 1) << p
    for j in range(R):
        x |= paridad(x & mascara(j, N)) << (1 << j)
    return x | paridad(x)          # la posición 0 completa la paridad par de toda la palabra


def decodifica(r, K=64):
    """Devuelve (dato, síndrome, err_simple, err_doble)."""
    R = bits_paridad(K)
    N = K + R + 1
    s = sum(paridad(r & mascara(j, N)) << j for j in range(R))
    pg = paridad(r)
    simple = pg == 1 and s < N             # un error: está en la posición s (s = 0: la paridad global)
    doble = (pg == 0 and s != 0) or (pg == 1 and s >= N)
    if simple:
        r ^= 1 << s
    dato = sum(((r >> p) & 1) << i for i, p in enumerate(posiciones(K)))
    return dato, s, int(simple), int(doble)


def matriz_h(K):
    """Filas de la matriz de control H (R filas de Hamming y la de paridad global), como listas de bits."""
    R = bits_paridad(K)
    N = K + R + 1
    filas = [[(p >> j) & 1 if p else 0 for p in range(N)] for j in range(R)]
    return filas + [[1] * N]
