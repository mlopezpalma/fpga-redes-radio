"""Modelo del CRC paralelo de rtl/crc.v y rtl/crc.vhd: la especificación, en enteros.

Tres maneras de calcular lo mismo, que deben coincidir:
  - crc_serie: el LFSR bit a bit (un bit de mensaje por paso), la definición;
  - matrices + paso_matriz: s' = A^D·s ⊕ B_D·d en GF(2), con A^D y B_D sacadas por superposición;
  - crc_mensaje: el diseño, D bits por ciclo.
Los vectores de GF(2) son enteros: el bit i del entero es la componente i.
"""
CRC32 = dict(W=32, POLY=0x04C11DB7, INIT=0xFFFFFFFF, XOROUT=0xFFFFFFFF, REFLEJADO=1)   # IEEE 802.3, zlib
CRC16_CCITT = dict(W=16, POLY=0x1021, INIT=0xFFFF, XOROUT=0x0000, REFLEJADO=0)          # CRC-16/CCITT-FALSE
CRC8 = dict(W=8, POLY=0x07, INIT=0x00, XOROUT=0x00, REFLEJADO=0)                         # CRC-8/SMBUS


def refleja(v, n):
    return int(f"{v:0{n}b}"[::-1], 2)


def paso_bit(s, b, W, POLY, REFLEJADO, **_):
    """Un paso del LFSR: entra un bit b del mensaje."""
    if REFLEJADO:
        fb = (s ^ b) & 1
        return (s >> 1) ^ (refleja(POLY, W) if fb else 0)
    fb = ((s >> (W - 1)) ^ b) & 1
    return ((s << 1) & ((1 << W) - 1)) ^ (POLY if fb else 0)


def paso(s, d, D, REFLEJADO, **p):
    """D pasos: el bit 0 de d entra primero si REFLEJADO, el D-1 si no (igual que rtl/crc.v)."""
    orden = range(D) if REFLEJADO else range(D - 1, -1, -1)
    for i in orden:
        s = paso_bit(s, (d >> i) & 1, REFLEJADO=REFLEJADO, **p)
    return s


def matrices(D=8, **p):
    """(A^D, B_D) por columnas: la columna j es la respuesta a un vector unidad (superposición)."""
    W = p["W"]
    a = [paso(1 << j, 0, D, **p) for j in range(W)]        # estado unidad, dato cero
    b = [paso(0, 1 << j, D, **p) for j in range(D)]        # estado cero, dato unidad
    return a, b


def filas(cols, W):
    """De columnas a filas: la fila i dice qué entradas se suman (XOR) en el bit i."""
    return [sum(((c >> i) & 1) << j for j, c in enumerate(cols)) for i in range(W)]


def paso_matriz(s, d, a, b):
    r = 0
    for j, c in enumerate(a):
        if (s >> j) & 1:
            r ^= c
    for j, c in enumerate(b):
        if (d >> j) & 1:
            r ^= c
    return r


def crc_mensaje(datos, D=8, **p):
    """CRC de una lista de palabras de D bits, como el diseño: estado INIT, D bits por ciclo, XOROUT."""
    s = p["INIT"]
    for d in datos:
        s = paso(s, d, D, **p)
    return s ^ p["XOROUT"]


def crc_serie(bits, **p):
    """La definición: un bit por paso, en el orden en que viajan."""
    s = p["INIT"]
    for b in bits:
        s = paso_bit(s, b, **p)
    return s ^ p["XOROUT"]


def bits_de(datos, D, REFLEJADO, **_):
    """Orden en que viajan los bits de cada palabra (LSB primero si REFLEJADO)."""
    orden = range(D) if REFLEJADO else range(D - 1, -1, -1)
    return [(d >> i) & 1 for d in datos for i in orden]


def con_crc(datos, **p):
    """Mensaje de bytes seguido de su CRC en el orden de la línea (LSB primero si REFLEJADO)."""
    c, n = crc_mensaje(datos, 8, **p), p["W"] // 8
    cola = [(c >> (8 * k)) & 0xFF for k in range(n)]
    return datos + (cola if p["REFLEJADO"] else cola[::-1])


def residuo(**p):
    """Estado (sin XOROUT) tras pasar un mensaje con su CRC: no depende del mensaje."""
    s = p["INIT"]
    for d in con_crc([0x12, 0x34, 0x56], **p):
        s = paso(s, d, 8, **p)
    return s


if __name__ == "__main__":
    import zlib
    msg = list(b"123456789")
    assert crc_mensaje(msg, **CRC32) == zlib.crc32(bytes(msg)) == 0xCBF43926
    a, b = matrices(8, **CRC32)
    s = CRC32["INIT"]
    for d in msg:
        s = paso_matriz(s, d, a, b)
    assert s ^ CRC32["XOROUT"] == 0xCBF43926
    print(f"CRC-32('123456789') = {crc_mensaje(msg, **CRC32):08X}, residuo {residuo(**CRC32):08X}")
    print(f"CRC-16/CCITT = {crc_mensaje(msg, **CRC16_CCITT):04X}, CRC-8 = {crc_mensaje(msg, **CRC8):02X}")
