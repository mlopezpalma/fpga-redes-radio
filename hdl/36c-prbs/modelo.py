"""Modelo del generador y comprobador PRBS 36c (bit a bit igual que rtl/prbs.v).

Polinomio x^N + x^T + 1: b[n] = b[n−N] XOR b[n−T]. PRBS7 = x^7 + x^6 + 1, PRBS31 = x^31 + x^28 + 1.
W bits por ciclo; el primero de la secuencia va en el bit W−1 (sale primero por la línea, como en 36a).
"""


def mascara(n):
    return (1 << n) - 1


def genera(n_pal, N=7, T=6, W=10, inyecta=()):
    """n_pal palabras de W bits tras el reset (estado inicial: todo unos). inyecta: índices de palabra en
    que se invierte el primer bit (el que sale primero)."""
    h = mascara(N)        # h bit i: el bit generado hace i + 1 pasos
    r = []
    for p in range(n_pal):
        pal = 0
        for _ in range(W):
            b = ((h >> (N - 1)) ^ (h >> (T - 1))) & 1
            h = ((h << 1) | b) & mascara(N)
            pal = (pal << 1) | b
        if p in inyecta:
            pal ^= 1 << (W - 1)
        r.append(pal)
    return r


def comprueba(palabras, N=7, T=6, W=10):
    """Comprobador autosincronizado: predice cada bit con los N recibidos antes. Devuelve, por palabra,
    (vector de error, errores acumulados). Las primeras ceil(N/W) palabras llenan el registro y no cuentan."""
    h, total, r = 0, 0, []
    llenado = -(-N // W)
    for k, pal in enumerate(palabras):
        e = 0
        for i in range(W):
            b = (pal >> (W - 1 - i)) & 1
            pred = ((h >> (N - 1)) ^ (h >> (T - 1))) & 1
            e = (e << 1) | (b ^ pred)
            h = ((h << 1) | b) & mascara(N)
        if k >= llenado:
            total = (total + bin(e).count("1")) & 0xFFFFFFFF
        r.append((e, total))
    return r


def secuencia_bits(N=7, T=6, n=None):
    """Un periodo (2^N − 1 bits) de la secuencia, en orden de salida."""
    return genera(n or (1 << N) - 1, N, T, 1)
