"""Modelo bit a bit de la capa de enlace CAN 2.0A de rtl/can_nodo.v: la especificación.

Trama de datos estándar: SOF (0), identificador de 11 bits, RTR, IDE, r0, DLC de 4 bits, datos (el byte 0
primero, cada byte del bit 7 al 0), CRC-15 de todo lo anterior, delimitador, hueco de ACK, delimitador, siete
bits de fin y tres de pausa. 0 = dominante, 1 = recesivo: el bus es el AND de lo que ponen los nodos.
Relleno: tras cinco bits iguales se inserta su complemento, de SOF al final del CRC.
"""
POLI15 = 0x4599     # x^15 + x^14 + x^10 + x^8 + x^7 + x^4 + x^3 + 1, sin el término x^15


def crc15(bits, s=0):
    for b in bits:
        fb = b ^ ((s >> 14) & 1)
        s = (s << 1) & 0x7FFF
        if fb:
            s ^= POLI15
    return s


def campos(ident, dlc, datos):
    """Bits sin relleno de SOF al último bit de datos."""
    n = min(dlc, 8)
    b = [0] + [(ident >> (10 - i)) & 1 for i in range(11)] + [0, 0, 0]
    b += [(dlc >> (3 - i)) & 1 for i in range(4)]
    for d in list(datos)[:n]:
        b += [(d >> (7 - i)) & 1 for i in range(8)]
    return b


def con_crc(ident, dlc, datos):
    b = campos(ident, dlc, datos)
    c = crc15(b)
    return b + [(c >> (14 - i)) & 1 for i in range(15)]


def rellena(bits):
    """Inserta el complemento tras cinco bits iguales; el bit insertado cuenta para la racha siguiente."""
    sal, ultimo, n = [], None, 0
    for b in bits:
        sal.append(b)
        n = n + 1 if b == ultimo else 1
        ultimo = b
        if n == 5:
            sal.append(1 - b)
            ultimo, n = 1 - b, 1
    return sal


def quita_relleno(bits):
    sal, ultimo, n = [], None, 0
    for b in bits:
        if n == 5:
            if b == ultimo:
                return sal, True
            ultimo, n = b, 1
            continue
        sal.append(b)
        n = n + 1 if b == ultimo else 1
        ultimo = b
    return sal, False


def trama(ident, dlc, datos, ack=True):
    """Bits del bus de una trama completa, con el ACK de un receptor y la pausa de tres bits."""
    return rellena(con_crc(ident, dlc, datos)) + [1, 0 if ack else 1, 1] + [1] * 7 + [1] * 3


def arbitraje(peticiones):
    """Orden en que salen al bus las tramas pedidas a la vez: gana el identificador menor (los bits
    dominantes son ceros y el bus es un AND). Devuelve la lista ordenada y los bits del bus."""
    orden = sorted(peticiones, key=lambda p: p[0])
    bus = []
    for ident, dlc, datos in orden:
        bus += trama(ident, dlc, datos)
    return orden, bus


def bus_and(*secuencias):
    n = max(len(s) for s in secuencias)
    return [min(s[i] if i < len(s) else 1 for s in secuencias) for i in range(n)]


# ---------------------------------------------------------------- longitudes y temporización
def bits_sin_relleno(n):
    """Trama estándar de n bytes con su pausa: 47 + 8n bits."""
    return 47 + 8 * n


def relleno_peor(n):
    """Bits de relleno en el peor caso: el primero tras 5 bits, después uno cada 4: ⌊(34 + 8n − 1)/4⌋."""
    return (34 + 8 * n - 1) // 4


def peor_patron(n):
    """Contenido que alcanza el relleno máximo (búsqueda en el modelo, para comprobar la fórmula)."""
    import itertools
    mejor, arg = -1, None
    for ident in range(0, 2048, 1):
        for d0 in (0x00, 0x0F, 0x1E, 0x3C, 0x78, 0xF0, 0xE1, 0xC3, 0x87):
            datos = [d0] * n
            s = len(rellena(con_crc(ident, n, datos))) - (34 + 8 * n)
            if s > mejor:
                mejor, arg = s, (ident, datos)
    return mejor, arg


def tolerancia(ps1, ps2, sjw, nbt):
    """Tolerancia del oscilador de cada nodo (Hartwich y Bassemir, 1999): las dos condiciones."""
    return min(ps1, ps2) / (2 * (13 * nbt - ps2)), sjw / (20 * nbt)


if __name__ == "__main__":
    b = [1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0]
    assert rellena(b) == [1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 1, 0, 0]
    assert quita_relleno(rellena(b)) == (b, False)
    t = con_crc(0x123, 2, [0xAB, 0xCD])
    assert crc15(t) == 0      # mensaje con su CRC: resto cero
    print("bits:", bits_sin_relleno(8), "peor relleno 8 bytes:", relleno_peor(8))
    print("tolerancias (PS1=3, PS2=3, SJW=2, NBT=10):", tolerancia(3, 3, 2, 10))
