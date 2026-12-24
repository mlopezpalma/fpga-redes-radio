"""Banco cocotb del receptor ADS-B: cada mensaje (bits, largo, síndrome y ciclo) igual que modelo.recibe()."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

LATENCIA = 2       # ciclos desde la muestra que cierra el mensaje hasta msg_val
CONOCIDOS = [
    "8D4840D6202CC371C32CE0576098",    # identificación: KLM1023
    "8D40621D58C382D690C8AC2863A7",    # posición en vuelo, trama par
    "8D40621D58C386435CC412692AD6",    # posición en vuelo, trama impar
    modelo.con_paridad("5D4840D6"),     # DF11, respuesta corta de 56 bits
]


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val_in.value = 0
    dut.i_in.value = 0
    dut.q_in.value = 0
    dut.umbral.value = modelo.UMBRAL
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def vigila(dut, salida, ciclo):
    """Anota (ciclo, msg, largo, sindrome) en cada msg_val."""
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        ciclo[0] += 1
        if int(dut.msg_val.value):
            salida.append((ciclo[0], int(dut.msg.value), int(dut.largo.value), int(dut.sindrome.value)))


async def pasa(dut, i, q, huecos=None):
    """Manda las muestras; huecos[n] = ciclos sin muestra antes de la n. Devuelve lo que sale y en qué
    ciclo entró cada muestra."""
    salida, ciclo, entrada = [], [0], []
    tarea = cocotb.start_soon(vigila(dut, salida, ciclo))
    for n in range(len(i)):
        for _ in range(huecos[n] if huecos else 0):
            dut.val_in.value = 0
            await RisingEdge(dut.clk)
        dut.i_in.value, dut.q_in.value, dut.val_in.value = i[n], q[n], 1
        await RisingEdge(dut.clk)
        entrada.append(ciclo[0] + 1)
    dut.val_in.value = 0
    for _ in range(LATENCIA + 2):
        await RisingEdge(dut.clk)
    tarea.cancel()
    return salida, entrada


def comprueba(salida, entrada, ref, ciclos=True):
    assert len(salida) == len(ref), f"{len(salida)} mensajes; el modelo da {len(ref)}"
    for (c, msg, lg, s), (n, msg_r, lg_r, s_r) in zip(salida, ref):
        assert (msg, lg, s) == (msg_r, lg_r, s_r), f"{msg:028X} {s:06X} ≠ {msg_r:028X} {s_r:06X}"
        if ciclos:
            assert c == entrada[n] + LATENCIA, f"sale en el ciclo {c}, no en {entrada[n] + LATENCIA}"


@cocotb.test()
async def tramas_conocidas(dut):
    """Los ejemplos de The 1090 MHz Riddle y un DF11: bits exactos y síndrome cero."""
    await arranca(dut)
    i, q, _ = modelo.senal(CONOCIDOS, semilla=1, hueco=(300, 400))
    salida, entrada = await pasa(dut, i, q)
    ref = modelo.recibe(list(zip(i, q)))
    comprueba(salida, entrada, ref)
    buenos = [msg >> (0 if lg else 56) for _, msg, lg, s in salida if s == 0]
    assert buenos == [int(h, 16) for h in CONOCIDOS], "faltan mensajes conocidos"


@cocotb.test()
async def error_de_un_bit(dut):
    """Un bit cambiado en cada posición de prueba: síndrome distinto de cero, el del modelo."""
    await arranca(dut)
    b = modelo.bits_de_hex(CONOCIDOS[0])
    malos = []
    for pos in (0, 5, 40, 87, 88, 111):
        bb = b.copy()
        bb[pos] ^= 1
        malos.append(modelo.hex_de_bits(bb))
    i, q, _ = modelo.senal(malos, semilla=2, hueco=(300, 400))
    salida, entrada = await pasa(dut, i, q)
    comprueba(salida, entrada, modelo.recibe(list(zip(i, q))))
    assert len(salida) >= len(malos) and all(s != 0 for *_, s in salida)


@cocotb.test()
async def aleatoria(dut):
    """40 DF17 al azar (semilla 45) con amplitudes de 15 a 300 sobre ruido σ = 10 y huecos en val_in."""
    await arranca(dut)
    rng = random.Random(45)
    import numpy as np
    gen = np.random.default_rng(45)
    i, q = [], []
    for _ in range(40):
        ii, qq, _ = modelo.senal([modelo.mensaje_aleatorio(gen)], amplitud=rng.uniform(15, 300),
                                 semilla=rng.randrange(1 << 30), hueco=(20, 260))
        i += ii
        q += qq
    huecos = [rng.choice([0, 0, 0, 1, 3]) for _ in i]
    salida, entrada = await pasa(dut, i, q, huecos)
    comprueba(salida, entrada, modelo.recibe(list(zip(i, q))), ciclos=False)


@cocotb.test()
async def grabacion(dut):
    """modes1.bin de dump1090: 356 868 muestras reales de un RTL-SDR, una por ciclo."""
    await arranca(dut)
    i, q = modelo.lee_grabacion()
    salida, entrada = await pasa(dut, i, q)
    ref = modelo.recibe_vec(i, q)
    comprueba(salida, entrada, ref)
    dut._log.info(f"{len(salida)} mensajes, {sum(1 for *_, s in salida if s == 0)} con síndrome cero")


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: preámbulo, primeros bits y salida del mensaje."""
    await arranca(dut)
    t = Traza(dut, ["val_in", "mag", "det", "datos", "mitad", "bit_ppm", "nbit", "msg_val"], "50a-adsb-preambulo")
    i, q, _ = modelo.senal([CONOCIDOS[0]], semilla=3, hueco=(6, 7))
    captura = cocotb.start_soon(t.captura(len(i) + 8))
    salida, entrada = await pasa(dut, i, q)
    await captura
    t.guarda()
    comprueba(salida, entrada, modelo.recibe(list(zip(i, q))))
