"""Modelo de referencia de 37b-viterbi: código convolucional de tasa 1/2 y su decodificador de Viterbi
con decisión blanda de Q bits, métricas módulo 2^W y trama terminada (bit a bit igual que rtl/).

Estado s = los K-1 últimos bits de entrada, el más reciente en el bit alto. Con la entrada u, el registro
del codificador es (u << (K-1)) | s, cada salida es la paridad de ese registro con su generador, y el
estado siguiente es (u << (K-2)) | (s >> 1). Por defecto, K = 7 con los generadores 171 y 133 (octal)
de IEEE 802.11, DVB-S y CCSDS.
"""
K, G0, G1, Q, W, A = 7, 0o171, 0o133, 3, 9, 9
LMAX = (1 << Q) - 1                 # símbolo blando: 0 = «seguro que 0», LMAX = «seguro que 1»
PEN = (K - 1) * 2 * LMAX + 1        # métrica inicial de los estados distintos de 0


def paridad(v):
    return bin(v).count("1") & 1


def salidas(u, s, k=K, g0=G0, g1=G1):
    reg = (u << (k - 1)) | s
    return paridad(reg & g0), paridad(reg & g1)


def codifica(bits, k=K, g0=G0, g1=G1):
    """Lista de (c0, c1) de cada bit; el que llama añade las K-1 colas a cero."""
    s, out = 0, []
    for u in bits:
        out.append(salidas(u, s, k, g0, g1))
        s = (u << (k - 2)) | (s >> 1)
    return out


def rama(r0, r1, c0, c1, lmax=LMAX):
    """Métrica de rama: distancia entre los símbolos blandos y los bits esperados."""
    return (lmax - r0 if c0 else r0) + (lmax - r1 if c1 else r1)


def acs(m, r0, r1, k=K, g0=G0, g1=G1, q=Q, w=W):
    """Un paso de sumar-comparar-elegir de todos los estados, módulo 2^w. Devuelve
    (métricas nuevas, decisiones); la decisión j es el bit bajo del predecesor."""
    S, mod, lmax = 1 << (k - 1), 1 << w, (1 << q) - 1
    nuevas, dec = [0] * S, 0
    for j in range(S):
        u, p0 = j >> (k - 2), (j << 1) & (S - 1)
        a = (m[p0] + rama(r0, r1, *salidas(u, p0, k, g0, g1), lmax)) % mod
        b = (m[p0 | 1] + rama(r0, r1, *salidas(u, p0 | 1, k, g0, g1), lmax)) % mod
        dif = (a - b) % mod
        elige = dif != 0 and dif < mod // 2          # a > b leído módulo 2^w
        nuevas[j] = b if elige else a
        dec |= int(elige) << j
    return nuevas, dec


def viterbi(r0s, r1s, k=K, g0=G0, g1=G1, q=Q, w=W):
    """Decodifica una trama terminada en el estado 0. Devuelve las parejas (posición, bit) en el orden en
    que las da el hardware: de la última posición de información a la 0 (las K-1 colas no salen)."""
    S, lmax = 1 << (k - 1), (1 << q) - 1
    pen = (k - 1) * 2 * lmax + 1
    m = [0] + [pen] * (S - 1)
    decisiones = []
    for r0, r1 in zip(r0s, r1s):
        m, d = acs(m, r0, r1, k, g0, g1, q, w)
        decisiones.append(d)
    s, sal = 0, []
    limite = len(decisiones) - (k - 1)
    for pos in range(len(decisiones) - 1, -1, -1):
        if pos < limite:
            sal.append((pos, s >> (k - 2)))
        s = ((s << 1) & (S - 1)) | ((decisiones[pos] >> s) & 1)
    return sal


def cuantifica(y, q=Q, paso=0.5):
    """Símbolo BPSK recibido (bit 0 → +1, bit 1 → −1) a Q bits: 0 si y es muy positivo, 2^Q − 1 si muy negativo."""
    import math
    if q == 1:
        return int(y < 0)
    v = math.floor(-y / paso) + (1 << (q - 1))
    return min(max(v, 0), (1 << q) - 1)


if __name__ == "__main__":
    import random
    rng = random.Random(1)
    info = [rng.getrandbits(1) for _ in range(40)]
    c = codifica(info + [0] * (K - 1))
    r0 = [LMAX * a for a, _ in c]
    r1 = [LMAX * b for _, b in c]
    dec = dict(viterbi(r0, r1))
    assert [dec[i] for i in range(40)] == info
    print("ok")
