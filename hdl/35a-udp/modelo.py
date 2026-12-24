"""Modelo de referencia de 35a-udp: la trama Ethernet II + IPv4 + UDP que sale por GMII, byte a byte.

Es la especificación del HDL (rtl/udp_tx.v y rtl/udp_tx.vhd). Solo usa enteros: el CRC-32 se calcula bit a bit
con el polinomio reflejado y la suma de comprobación de IPv4 con aritmética en complemento a uno. El banco
lo compara además con una referencia independiente (scapy, o struct + zlib.crc32).
"""

# valores por defecto de los parámetros del HDL
MAC_DST = 0xFFFF_FFFF_FFFF         # difusión: la acepta cualquier tarjeta
MAC_SRC = 0x02_00_00_00_00_30      # dirección local administrada (bit 1 del primer byte a 1)
IP_SRC = 0xC0A8_0A1E               # 192.168.10.30
IP_DST = 0xC0A8_0A01               # 192.168.10.1
PUERTO_SRC = 30000
PUERTO_DST = 30001
TTL = 64
LONG = 64                          # bytes de carga útil (≥ 18 para no necesitar relleno)

PREAMBULO = bytes([0x55] * 7 + [0xD5])
CABECERA = 14 + 20 + 8              # Ethernet II, IPv4 sin opciones y UDP
HUECO = 12                          # separación mínima entre tramas, en bytes (96 bits)
LATENCIA = 2                        # ciclos desde «envia» hasta el primer byte del preámbulo


def crc32(datos: bytes, c: int = 0xFFFF_FFFF) -> int:
    """CRC-32 de IEEE 802.3, reflejado, bit a bit (sin el complemento final)."""
    for b in datos:
        for i in range(8):
            if (c ^ (b >> i)) & 1:
                c = (c >> 1) ^ 0xEDB8_8320
            else:
                c >>= 1
    return c


def fcs(datos: bytes) -> bytes:
    """Los cuatro bytes del FCS en el orden en que salen: el complemento del CRC, byte bajo primero."""
    v = crc32(datos) ^ 0xFFFF_FFFF
    return bytes((v >> (8 * k)) & 0xFF for k in range(4))


def pliega(s: int) -> int:
    """Suma en complemento a uno: devuelve los acarreos por encima del bit 15 hasta que no quede ninguno."""
    while s >> 16:
        s = (s & 0xFFFF) + (s >> 16)
    return s


def suma_ip(cab: bytes) -> int:
    """Suma de comprobación de RFC 1071 de una cabecera con el campo de suma a cero."""
    return ~pliega(sum((cab[i] << 8) | cab[i + 1] for i in range(0, len(cab), 2))) & 0xFFFF


def palabras_ip(ident: int, long=LONG, ip_src=IP_SRC, ip_dst=IP_DST, ttl=TTL) -> list[int]:
    """Las diez palabras de 16 bits de la cabecera IPv4, con la suma a cero."""
    return [0x4500, 20 + 8 + long, ident & 0xFFFF, 0x4000, (ttl << 8) | 17, 0,
            ip_src >> 16, ip_src & 0xFFFF, ip_dst >> 16, ip_dst & 0xFFFF]


def constante_ip(long=LONG, ip_src=IP_SRC, ip_dst=IP_DST, ttl=TTL) -> int:
    """Suma plegada de las palabras fijas (todas salvo la identificación): la calcula el HDL al elaborar."""
    p = palabras_ip(0, long, ip_src, ip_dst, ttl)
    return pliega(sum(p))


def cabecera(ident: int, long=LONG, mac_dst=MAC_DST, mac_src=MAC_SRC, ip_src=IP_SRC, ip_dst=IP_DST,
             psrc=PUERTO_SRC, pdst=PUERTO_DST, ttl=TTL) -> bytes:
    """Los 42 bytes de cabecera: Ethernet II, IPv4 (con su suma) y UDP (con la suma a cero, permitida en IPv4)."""
    eth = mac_dst.to_bytes(6, "big") + mac_src.to_bytes(6, "big") + (0x0800).to_bytes(2, "big")
    p = palabras_ip(ident, long, ip_src, ip_dst, ttl)
    ip = b"".join(w.to_bytes(2, "big") for w in p)
    p[5] = suma_ip(ip)
    ip = b"".join(w.to_bytes(2, "big") for w in p)
    udp = psrc.to_bytes(2, "big") + pdst.to_bytes(2, "big") + (8 + long).to_bytes(2, "big") + bytes(2)
    return eth + ip + udp


def trama(carga: bytes, ident: int, **kw) -> bytes:
    """Lo que sale por txd mientras tx_en vale 1: preámbulo, SFD, cabeceras, carga y FCS."""
    cuerpo = cabecera(ident, len(carga), **kw) + bytes(carga)
    return PREAMBULO + cuerpo + fcs(cuerpo)


RESIDUO = 0xDEBB_20E3   # CRC (sin complementar) de cualquier trama correcta seguida de su FCS: ~0x2144DF1C


if __name__ == "__main__":
    t = trama(bytes(range(LONG)), 0)
    print(len(t), t.hex())
    print(hex(crc32(t[8:])), hex(constante_ip()))
