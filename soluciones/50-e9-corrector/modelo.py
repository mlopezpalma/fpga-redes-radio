"""Modelo del corrector de un bit de rtl/corrector.v: si el síndrome es el de un error en una sola posición,
cambia ese bit. Los 112 síndromes de un bit son distintos (calculos/cap50.py lo comprueba)."""
G = 0x1FFF409


def resto(bits):
    r = 0
    for b in bits:
        r = (r << 1) | b
        if r >> 24:
            r ^= G
    return r


def sindrome_bit(k):
    """Síndrome de un error en el bit k (0 = el primero que llega) de un mensaje de 112 bits: x^(111−k) mod G."""
    return resto([1 if j == k else 0 for j in range(112)])


TABLA = [sindrome_bit(k) for k in range(112)]


def corrige(msg, largo, sind):
    """msg alineado a la izquierda (112 bits). Devuelve (msg corregido, ok, corregido)."""
    mascara = 0
    for p in range(112 if largo else 56):
        s = TABLA[p] if largo else TABLA[p + 56]   # un mensaje corto es el final de uno largo
        if sind == s:
            mascara |= 1 << (111 - p)
    return msg ^ mascara, int(sind == 0 or mascara != 0), int(mascara != 0)
