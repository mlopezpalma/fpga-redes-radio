"""Modelo del codificador TMDS: el algoritmo de la figura 3-5 de la norma
DVI 1.0 (DDWG, 1999), escrito bit a bit como en la norma, y el decodificador
de la figura 3-6.

Las listas de bits van en el orden de la norma: q[0] se transmite primero.
Un carácter de 10 bits como entero lleva q[0] en el bit menos significativo.
"""
LATENCIA = 2   # ciclos de la entrada a la salida en rtl/tmds.v y rtl/tmds.vhd

# Caracteres de control: q_out[0:9] como los escribe la norma (q[0] a la izquierda)
CONTROL_NORMA = {0b00: "0010101011", 0b01: "1101010100",
                 0b10: "0010101010", 0b11: "1101010101"}


def bits(v, n):
    return [(v >> i) & 1 for i in range(n)]


def entero(b):
    return sum(x << i for i, x in enumerate(b))


def control(c):
    """Carácter de control para (C1, C0) = c, como entero con q[0] en el bit 0."""
    return entero([int(ch) for ch in CONTROL_NORMA[c]])


def etapa1(d):
    """Primera etapa: d (8 bits) → q_m[0:8] con mínimas transiciones."""
    D = bits(d, 8)
    n1 = sum(D)
    xnor = n1 > 4 or (n1 == 4 and D[0] == 0)
    q = [D[0]]
    for i in range(1, 8):
        q.append(1 - (q[i - 1] ^ D[i]) if xnor else q[i - 1] ^ D[i])
    q.append(0 if xnor else 1)
    return q


def codifica(de, c, d, cnt):
    """Un carácter: (q_out como entero, cnt nuevo). Figura 3-5, rama a rama."""
    if not de:
        return control(c), 0
    qm = etapa1(d)
    n1 = sum(qm[:8])
    n0 = 8 - n1
    if cnt == 0 or n1 == n0:
        q9 = 1 - qm[8]
        q07 = qm[:8] if qm[8] else [1 - b for b in qm[:8]]
        cnt = cnt + (n1 - n0 if qm[8] else n0 - n1)
    elif (cnt > 0 and n1 > n0) or (cnt < 0 and n0 > n1):
        q9 = 1
        q07 = [1 - b for b in qm[:8]]
        cnt = cnt + 2 * qm[8] + (n0 - n1)
    else:
        q9 = 0
        q07 = qm[:8]
        cnt = cnt - 2 * (1 - qm[8]) + (n1 - n0)
    return entero(q07 + [qm[8], q9]), cnt


def decodifica(q):
    """Figura 3-6: ("c", C) si es un carácter de control; ("d", D) si es un dato."""
    for c in range(4):
        if q == control(c):
            return "c", c
    D = bits(q, 10)
    if D[9]:
        D[:8] = [1 - b for b in D[:8]]
    Q = [D[0]]
    for i in range(1, 8):
        Q.append(D[i] ^ D[i - 1] if D[8] else 1 - (D[i] ^ D[i - 1]))
    return "d", entero(Q)


def secuencia(entradas):
    """entradas: (de, c, d) desde el reset. Devuelve los q_out y los cnt."""
    cnt, qs, cnts = 0, [], []
    for de, c, d in entradas:
        q, cnt = codifica(de, c, d, cnt)
        qs.append(q)
        cnts.append(cnt)
    return qs, cnts


def disparidad(q):
    """Unos menos ceros de un carácter de 10 bits."""
    return 2 * bin(q).count("1") - 10
