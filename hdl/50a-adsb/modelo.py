"""Modelo del receptor de Mode S / ADS-B de rtl/adsb.v y rtl/adsb.vhd: la especificación, en enteros.

Entra una muestra IQ por paso (2 MS/s, un chip de 0,5 µs por muestra). Por cada mensaje detectado sale
(n, msg, largo, sindrome): n es el índice de la muestra que cierra el mensaje; msg, los 112 bits alineados a la
izquierda (un mensaje corto deja 56 ceros a la derecha); largo, 1 si son 112 bits; sindrome, el resto de dividir
el mensaje entero entre G(x): 0 en un DF17 correcto.

También genera tramas sintéticas (trama_iq, senal) y lee la grabación libre de dump1090 (lee_grabacion).
"""
from pathlib import Path

import numpy as np

W = 12                      # bits con signo de I y Q
K = 4                       # razón mínima entre la media de los pulsos y la del silencio
UMBRAL = 120                # suma mínima de los cuatro pulsos (ruido de la grabación ≈ 10 por muestra)
PULSOS = (0, 2, 7, 9)       # chips del preámbulo con pulso: 0; 1,0; 3,5 y 4,5 µs
SILENCIO = (4, 5, 11, 12, 13, 14)   # chips que siguen en silencio aunque la trama llegue media muestra tarde
PREAMBULO = "1010000101000000"
G = 0x1FFF409               # x^24 + x^23 + ... + x^10 + x^3 + 1
POLY = G & 0xFFFFFF         # sin el término x^24, como lo pide hdl/34c-crc
GRABACION = Path(__file__).resolve().parent / "datos" / "modes1.bin"


# ---------------------------------------------------------------- CRC-24
def paso_crc(s, b):
    """Un paso del LFSR de hdl/34c-crc (W = 24, D = 1, sin reflejar, INIT = 0): s·x + b·x^24 mod G."""
    fb = ((s >> 23) ^ b) & 1
    return ((s << 1) & 0xFFFFFF) ^ (POLY if fb else 0)


def paridad(bits):
    """Paridad de los bits de datos: M(x)·x^24 mod G(x)."""
    s = 0
    for b in bits:
        s = paso_crc(s, b)
    return s


def resto(bits):
    """Resto de la división larga del mensaje entero entre G(x) (la definición, para comprobar)."""
    r = 0
    for b in bits:
        r = (r << 1) | b
        if r >> 24:
            r ^= G
    return r


def bits_de_hex(h):
    n = len(h) * 4
    v = int(h, 16)
    return [(v >> (n - 1 - k)) & 1 for k in range(n)]


def hex_de_bits(bits):
    return f"{int(''.join(map(str, bits)), 2):0{len(bits) // 4}X}"


def con_paridad(hex_datos):
    """Añade los 24 bits de paridad a 32 o 88 bits de datos (DF11 o DF17 con II = 0)."""
    b = bits_de_hex(hex_datos)
    return hex_datos.upper() + f"{paridad(b):06X}"


# ---------------------------------------------------------------- el receptor
def magnitud(i, q):
    """max(|I|, |Q|) + min(|I|, |Q|)/2: sin multiplicadores, error entre 0 y +11,8 %."""
    a, b = abs(i), abs(q)
    return max(a, b) + (min(a, b) >> 1)


def detecta(v, umbral=UMBRAL, k=K):
    """v: 16 magnitudes, la más antigua primero. Suma de pulsos > umbral,
    media de pulsos > k·media del silencio y forma: 0 > 1 < 2 > 3, 6 < 7 > 8 < 9."""
    p = sum(v[c] for c in PULSOS)
    s = sum(v[c] for c in SILENCIO)
    forma = v[0] > v[1] < v[2] > v[3] and v[6] < v[7] > v[8] < v[9]
    return p > umbral and 3 * p > 2 * k * s and forma


def recibe(iq, umbral=UMBRAL, k=K):
    """iq: lista de (i, q) enteros. Devuelve los (n, msg, largo, sindrome) del
    hardware. Un preámbulo en medio de un mensaje lo abandona y empieza otro:
    con k ≥ 3, unos datos limpios no pueden parecer un preámbulo."""
    ventana = [0] * 16
    datos = False
    salida = []
    for n, (i, q) in enumerate(iq):
        m = magnitud(i, q)
        ventana = ventana[1:] + [m]
        if detecta(ventana, umbral, k):
            datos, mitad, bits = True, 0, []
            continue
        if not datos:
            continue
        if mitad == 0:
            a, mitad = m, 1
            continue
        bits.append(1 if a > m else 0)       # PPM: pulso en la primera mitad = 1
        mitad = 0
        largo = bits[0]                       # DF ≥ 16: 112 bits
        if len(bits) == (112 if largo else 56):
            sind = paridad(bits[:-24]) ^ int("".join(map(str, bits[-24:])), 2)
            msg = int("".join(map(str, bits)), 2) << (0 if largo else 56)
            salida.append((n, msg, largo, sind))
            datos = False
    return salida


def magnitudes(i, q):
    i, q = np.asarray(i, np.int64), np.asarray(q, np.int64)
    a, b = np.abs(i), np.abs(q)
    return np.maximum(a, b) + (np.minimum(a, b) >> 1)


def detecciones(m, umbral=UMBRAL, k=K):
    """Índices n en los que la ventana que acaba en n pasa las tres condiciones (NumPy)."""
    n = len(m)
    mp = np.concatenate([np.zeros(15, np.int64), m])
    v = [mp[c:c + n] for c in range(16)]
    p = sum(v[c] for c in PULSOS)
    s = sum(v[c] for c in SILENCIO)
    forma = (v[0] > v[1]) & (v[2] > v[1]) & (v[2] > v[3]) & (v[7] > v[6]) & (v[7] > v[8]) & (v[9] > v[8])
    return np.flatnonzero((p > umbral) & (3 * p > 2 * k * s) & forma)


def recibe_vec(i, q, umbral=UMBRAL, k=K):
    """Lo mismo que recibe(), con NumPy para la detección (curvas de Monte Carlo y la grabación entera)."""
    m = magnitudes(i, q)
    n = len(m)
    cand = detecciones(m, umbral, k)
    salida = []
    for j, t in enumerate(cand):
        if t + 2 >= n:
            break
        nb = 112 if m[t + 1] > m[t + 2] else 56
        fin = t + 2 * nb
        if fin >= n or (j + 1 < len(cand) and cand[j + 1] <= fin):
            continue                          # no cabe, o la abandona un preámbulo posterior
        bits = [int(x) for x in (m[t + 1:t + 1 + 2 * nb:2] > m[t + 2:t + 2 + 2 * nb:2])]
        sind = paridad(bits[:-24]) ^ int("".join(map(str, bits[-24:])), 2)
        msg = int("".join(map(str, bits)), 2) << (0 if nb == 112 else 56)
        salida.append((int(fin), msg, bits[0], sind))
    return salida


# ---------------------------------------------------------------- señales de prueba
def chips(hex_msg):
    """Preámbulo de 16 chips y dos chips por bit (1 → 10, 0 → 01): un chip por muestra a 2 MS/s."""
    c = [int(x) for x in PREAMBULO]
    for b in bits_de_hex(hex_msg):
        c += [1, 0] if b else [0, 1]
    return c


def senal(mensajes, amplitud=300, sigma=10.0, semilla=45, hueco=(40, 200), w=W):
    """Tramas en ruido gaussiano complejo, cada una con su fase al azar, cuantificadas a w bits con signo.
    Devuelve (i, q, inicios): listas de enteros y la muestra donde empieza cada preámbulo."""
    rng = np.random.default_rng(semilla)
    env, inicios = [], []
    for h in mensajes:
        env += [0.0] * int(rng.integers(*hueco))
        inicios.append(len(env))
        fase = np.exp(1j * rng.uniform(0, 2 * np.pi))
        env += [amplitud * c * fase for c in chips(h)]
    env += [0.0] * int(rng.integers(*hueco))
    z = np.array(env, complex) + sigma * (rng.standard_normal(len(env)) + 1j * rng.standard_normal(len(env)))
    lim = (1 << (w - 1)) - 1
    i = np.clip(np.round(z.real), -lim, lim).astype(int)
    q = np.clip(np.round(z.imag), -lim, lim).astype(int)
    return i.tolist(), q.tolist(), inicios


def lee_grabacion(ruta=GRABACION):
    """modes1.bin de dump1090 (BSD-3): bytes sin signo I, Q, I, Q… de un RTL-SDR a 2 MS/s.
    2·b − 255 los centra sin sesgo en enteros impares entre −255 y 255 (caben en 12 bits)."""
    b = np.frombuffer(Path(ruta).read_bytes(), np.uint8).astype(int)
    return (2 * b[0::2] - 255).tolist(), (2 * b[1::2] - 255).tolist()


def mensaje_aleatorio(rng):
    """DF17 con dirección y carga al azar, y su paridad."""
    datos = (0x8D << 80) | (int(rng.integers(0, 1 << 24)) << 56) | int(rng.integers(0, 1 << 56))
    return con_paridad(f"{datos:022X}")


if __name__ == "__main__":
    ok = "8D4840D6202CC371C32CE0576098"          # identificación KLM1023 (The 1090 MHz Riddle)
    assert resto(bits_de_hex(ok)) == 0 and con_paridad(ok[:22]) == ok
    assert con_paridad("8D406B902015A678D4D220") == "8D406B902015A678D4D220AA4BDA"
    i, q, _ = senal([ok, "8D40621D58C382D690C8AC2863A7", con_paridad("5D4840D6")])
    for n, msg, largo, s in recibe(list(zip(i, q))):
        print(n, f"{msg:028X}", largo, f"{s:06X}")
    i, q = lee_grabacion()
    r = recibe(list(zip(i, q)))
    buenos = [x for x in r if x[3] == 0]
    assert recibe_vec(i, q) == r
    print(f"grabación: {len(i)} muestras, {len(r)} detecciones, {len(buenos)} con CRC bueno")
    for n, msg, largo, s in buenos:
        print(f"{msg >> (0 if largo else 56):0{28 if largo else 14}X}")
