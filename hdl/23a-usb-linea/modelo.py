"""Modelo bit a bit de la línea USB de velocidad completa (12 Mb/s) de rtl/usb_linea.v: la especificación.

USB 2.0, cap. 7 y 8: los bits de cada byte viajan del menos significativo al más; tras seis unos seguidos se
inserta un cero (relleno, antes del NRZI); NRZI: un 0 cambia el estado de la línea, un 1 lo mantiene. El paquete
empieza con SYNC (el byte 0x80: KJKJKJKK) y acaba con EOP (SE0 dos bits y J uno). Estados de la línea en FS:
J = (D+, D−) = (1, 0), K = (0, 1), SE0 = (0, 0).
CRC5 (fichas) y CRC16 (datos) cubren los bits que siguen al PID, en el orden de la línea, sin el relleno.
"""
J, K, SE0 = "J", "K", "0"
NIVELES = {J: (1, 0), K: (0, 1), SE0: (0, 0)}

# PID: los 4 bits bajos y su complemento en los altos
PID = {"OUT": 0xE1, "IN": 0x69, "SOF": 0xA5, "SETUP": 0x2D, "DATA0": 0xC3, "DATA1": 0x4B,
       "ACK": 0xD2, "NAK": 0x5A, "STALL": 0x1E}


def bits_lsb(datos):
    """Bits de una lista de bytes en el orden de la línea (bit 0 primero)."""
    return [(d >> i) & 1 for d in datos for i in range(8)]


def bytes_lsb(bits):
    return [sum(b << i for i, b in enumerate(bits[k:k + 8])) for k in range(0, len(bits) - len(bits) % 8, 8)]


# ---------------------------------------------------------------- CRC (registro reflejado, el bit que llega primero)
def crc_reg(bits, ancho, poli_r, s=None):
    """Registro del LFSR tras pasar los bits; poli_r es el polinomio reflejado (sin el término de mayor grado)."""
    s = (1 << ancho) - 1 if s is None else s
    for b in bits:
        fb = (s ^ b) & 1
        s >>= 1
        if fb:
            s ^= poli_r
    return s


def crc5(bits):
    """CRC-5/USB: x^5 + x^2 + 1, inicial 11111, invertido. Devuelve el valor a enviar (bit 0 primero)."""
    return crc_reg(bits, 5, 0x14) ^ 0x1F


def crc16(bits):
    """CRC-16/USB: x^16 + x^15 + x^2 + 1, inicial 0xFFFF, invertido; se envía el bit 0 primero."""
    return crc_reg(bits, 16, 0xA001) ^ 0xFFFF


def residuo5():
    """Registro que queda tras pasar unos bits y su CRC5: constante, no depende de los bits."""
    b = [1, 0, 1, 1, 0, 0, 0, 1, 0, 1, 1]
    return crc_reg(b + [(crc5(b) >> i) & 1 for i in range(5)], 5, 0x14)


def residuo16():
    b = bits_lsb([0x12, 0x34, 0x56])
    return crc_reg(b + [(crc16(b) >> i) & 1 for i in range(16)], 16, 0xA001)


def ficha(pid, dir_, endp):
    """Paquete ficha (token): PID, 7 bits de dirección, 4 de punto final y CRC5 de esos 11 bits."""
    campo = dir_ | (endp << 7)
    b = [(campo >> i) & 1 for i in range(11)]
    v = campo | (crc5(b) << 11)
    return [PID[pid], v & 0xFF, v >> 8]


def datos_con_crc(pid, carga):
    """Paquete de datos: PID, carga y CRC16 de la carga (el bit 0 del CRC primero)."""
    c = crc16(bits_lsb(carga))
    return [PID[pid], *carga, c & 0xFF, c >> 8]


# ---------------------------------------------------------------- relleno y NRZI
def rellena(bits, unos=0):
    """Inserta un 0 tras seis unos seguidos. unos: los que ya llevaba la cuenta (el SYNC deja uno)."""
    sal = []
    for b in bits:
        sal.append(b)
        unos = unos + 1 if b else 0
        if unos == 6:
            sal.append(0)
            unos = 0
    return sal


def quita_relleno(bits):
    """Inverso de rellena: (bits, error). Error si tras seis unos llega otro uno."""
    sal, unos = [], 0
    for b in bits:
        if unos == 6:
            if b:
                return sal, True
            unos = 0
            continue
        sal.append(b)
        unos = unos + 1 if b else 0
    return sal, False


def nrzi(bits, estado=J):
    sal = []
    for b in bits:
        if b == 0:
            estado = K if estado == J else J
        sal.append(estado)
    return sal


def de_nrzi(estados, estado=J):
    sal = []
    for e in estados:
        sal.append(1 if e == estado else 0)
        estado = e
    return sal


def paquete(datos, crc16_detras=False):
    """Estados de la línea, uno por bit, de un paquete completo: SYNC, datos (y CRC16), EOP.
    Si crc16_detras, se añade el CRC16 de los bytes que siguen al primero (el PID), como hace el emisor."""
    datos = list(datos)
    if crc16_detras:
        c = crc16(bits_lsb(datos[1:]))
        datos += [c & 0xFF, c >> 8]
    b = bits_lsb([0x80] + datos)
    return nrzi(rellena(b)) + [SE0, SE0, J]


def recibe(estados):
    """Decodifica estados de la línea (uno por bit, desde el reposo J): lista de dict por paquete."""
    paquetes, i, n = [], 0, len(estados)
    while i < n:
        if estados[i] != K:      # reposo: espera el primer K del SYNC
            i += 1
            continue
        j = i
        while j < n and estados[j] != SE0:
            j += 1
        bits = de_nrzi(estados[i:j], J if i == 0 else estados[i - 1])
        k = 0
        while k < len(bits) and bits[k] == 0:     # ceros del SYNC hasta su 1
            k += 1
        cuerpo, err = quita_relleno(bits[k:])   # el 1 del SYNC cuenta para el relleno
        cuerpo = cuerpo[1:]
        d = bytes_lsb(cuerpo)
        resto = cuerpo[8:]
        paquetes.append({"bytes": d, "error": err or len(cuerpo) % 8 != 0,
                         "crc16_ok": crc_reg(resto, 16, 0xA001) == residuo16(),
                         "crc5_ok": crc_reg(resto, 5, 0x14) == residuo5()})
        i = j + 1
    return paquetes


# ---------------------------------------------------------------- tolerancia del muestreo (teoría de la ec. tolerancia)
def tolerancia(N=4, s=2, L=7):
    """Error relativo de la velocidad que aguanta un receptor que muestrea N veces por bit, toma la muestra s
    ciclos después de ver un cambio y ve como mucho L bits sin cambio: (máximo positivo, máximo negativo).
    ε > 0 (bits largos): la muestra s + N·L no debe llegar antes del cambio siguiente; ε < 0: la muestra
    s + N·(L − 1) debe caer antes del fin del bit, con el cambio visto hasta un ciclo tarde."""
    return s / (N * L), (N - 1 - s) / (N * L)


def sobrecarga_relleno_peor():
    """Peor caso: un cero cada seis unos → 7 bits por 6."""
    return 7 / 6


def relleno_medio(n_bits, ensayos=2000, semilla=22):
    """Bits de relleno medios por bit con datos al azar (simulación del modelo)."""
    import random
    rng = random.Random(semilla)
    tot = 0
    for _ in range(ensayos):
        b = [rng.getrandbits(1) for _ in range(n_bits)]
        tot += len(rellena(b)) - n_bits
    return tot / (ensayos * n_bits)


if __name__ == "__main__":
    b = bits_lsb(list(b"123456789"))
    assert crc16(b) == 0xB4C8, hex(crc16(b))            # valor de control de CRC-16/USB
    assert crc5(b) == 0x19, hex(crc5(b))                # valor de control de CRC-5/USB
    assert ficha("SETUP", 0, 0) == [0x2D, 0x00, 0x10]   # SETUP a la dirección 0, punto final 0
    assert paquete([PID["ACK"]])[:8] == list("KJKJKJKK")
    p = recibe([J] * 3 + paquete(datos_con_crc("DATA0", [0xFF] * 8)) + [J] * 2)
    assert p[0]["crc16_ok"] and not p[0]["error"] and p[0]["bytes"][1:9] == [0xFF] * 8
    print(f"residuos: CRC5 {residuo5():05b}, CRC16 {residuo16():016b}; tolerancia {tolerancia()}")
    print(f"relleno medio {relleno_medio(1000, 200):.5f} por bit; teoría 1/126 = {1/126:.5f}")
