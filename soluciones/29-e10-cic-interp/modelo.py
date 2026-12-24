"""Modelo del CIC interpolador (ejercicio 24.10): N peines a la tasa baja, relleno con R − 1 ceros y N
integradores a la tasa alta. Registros de B = WIN + N·clog2(R·M) bits que dan la vuelta; la ganancia es
(R·M)^N / R = 2^SH y la salida son los WOUT bits desde el SH, ganancia 1 si R·M es potencia de dos."""
R, N, M = 8, 3, 1
WIN, WOUT = 16, 16
LATENCIA = N + 2          # flancos desde x_val hasta la primera y_val de su ráfaga


def log2_techo(v):
    return (v - 1).bit_length()


B = WIN + N * log2_techo(R * M)
SH = N * log2_techo(R * M) - log2_techo(R)


def envuelve(v, b=B):
    v &= (1 << b) - 1
    return v - (1 << b) if v >> (b - 1) else v


def cic_int(xs, r=R, n=N, m=M):
    """R salidas por cada entrada; estado inicial nulo."""
    dl = [[0] * m for _ in range(n)]
    ig = [0] * n
    ys = []
    for x in xs:
        u = x
        for k in range(n):
            v = envuelve(u - dl[k][-1])
            dl[k] = [u] + dl[k][:-1]
            u = v
        for i in range(r):
            ent = u if i == 0 else 0
            ig = [envuelve(ig[0] + ent)] + [envuelve(ig[j] + ig[j - 1]) for j in range(1, n)]
            ys.append(envuelve(ig[n - 1] >> SH, WOUT))
    return ys
