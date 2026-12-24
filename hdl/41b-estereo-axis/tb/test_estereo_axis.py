"""Banco cocotb de 41b-estereo-axis: fuente y destino AXI-Stream al azar contra el modelo, y registros AXI4-Lite
con el maestro de 13a-axi-lite."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
sys.path.insert(0, str(REPO / "hdl" / "13a-axi-lite" / "tb"))
from maestro import MaestroAxiLite  # noqa: E402
from traza import Traza  # noqa: E402

OKAY, SLVERR = 0, 2


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroAxiLite(dut)
    dut.s_axis_tvalid.value = 0
    dut.s_axis_tdata.value = 0
    dut.s_axis_tlast.value = 0
    dut.m_axis_tready.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    return m


async def flujo(dut, entrada, esperado, p, q, semilla):
    """Fuente con probabilidad p de tener dato y destino con probabilidad q de aceptar. Compara cada palabra,
    comprueba que la salida no cambia mientras espera y devuelve (ciclos, paradas, esperas) contados aquí."""
    rng = random.Random(semilla)
    recibidos, i, pendiente, ciclos, parada = [], 0, False, 0, None
    paradas = esperas = 0
    while len(recibidos) < len(esperado):
        if not pendiente and i < len(entrada) and rng.random() < p:
            pendiente = True
            dut.s_axis_tdata.value = entrada[i]
        dut.s_axis_tvalid.value = int(pendiente)
        listo = int(rng.random() < q)
        dut.m_axis_tready.value = listo
        await ReadOnly()
        mv = int(dut.m_axis_tvalid.value)
        salida = (dut.m_axis_tdata.value.to_unsigned(), int(dut.m_axis_tlast.value)) if mv else None
        if parada is not None:
            assert mv and salida == parada, "la salida cambió con TVALID alto y sin TREADY"
        parada = salida if (mv and not listo) else None
        paradas += mv and not listo
        esperas += int(dut.s_axis_tready.value) and not pendiente
        if mv and listo:
            recibidos.append(salida)
        if pendiente and int(dut.s_axis_tready.value):
            pendiente = False
            i += 1
        await RisingEdge(dut.clk)
        ciclos += 1
    malos = [k for k, (a, b) in enumerate(zip(recibidos, esperado)) if a != b]
    assert not malos, f"{len(malos)} palabras distintas; la primera en {malos[0]}"
    return ciclos, paradas, esperas


@cocotb.test()
async def contrapresion(dut):
    """Dos imágenes de la escena con fuente y destino al azar (p = 0,8, q = 0,6, semilla 36); los contadores de
    PARADAS, ESPERAS e IMAGENES coinciden con los del banco."""
    izq, der, _ = modelo.sad.escena(sigma=4)
    m = await arranca(dut)
    ent = modelo.entrada(izq, der) * 2
    esp = modelo.palabras(izq, der) * 2
    _, paradas, esperas = await flujo(dut, ent, esp, 0.8, 0.6, 36)
    dut.s_axis_tvalid.value = 0
    dut.m_axis_tready.value = 0
    await RisingEdge(dut.clk)
    assert (await m.lee(0x08))[0] == 2
    assert (await m.lee(0x0C))[0] == paradas
    assert (await m.lee(0x10))[0] >= esperas


@cocotb.test()
async def caudal(dut):
    """Fuente y destino siempre listos: una palabra por ciclo; la imagen tarda N + LAT ciclos (LAT = 41a + 1)."""
    izq, der, _ = modelo.sad.escena(sigma=4)
    await arranca(dut)
    t = Traza(dut, ["s_axis_tvalid", "s_axis_tready", "s_axis_tdata", "m_axis_tvalid", "m_axis_tready",
                    "m_axis_tdata", "m_axis_tlast"], "41b-estereo-axis")
    captura = cocotb.start_soon(t.captura(40))
    ciclos, paradas, _ = await flujo(dut, modelo.entrada(izq, der), modelo.palabras(izq, der), 1.0, 1.0, 1)
    await captura
    t.guarda()
    n = modelo.ANCHO * modelo.ALTO
    assert paradas == 0
    assert ciclos == n + modelo.LAT, f"{ciclos} ciclos"


@cocotb.test()
async def destino_lento(dut):
    """Destino que acepta una de cada cuatro veces (q = 0,25): los créditos frenan la entrada sin perder nada."""
    rng = random.Random(36)
    izq = [[rng.randrange(256) for _ in range(160)] for _ in range(120)]
    der = [[rng.randrange(256) for _ in range(160)] for _ in range(120)]
    await arranca(dut)
    await flujo(dut, modelo.entrada(izq, der), modelo.palabras(izq, der), 1.0, 0.25, 7)


@cocotb.test()
async def registros(dut):
    """ID, GEOMETRIA, DISPARIDADES, SLVERR en 0x1C y CTRL, que vuelve al primer píxel de la imagen."""
    m = await arranca(dut)
    assert (await m.lee(0x00))[:2] == (modelo.ID, OKAY)
    assert (await m.lee(0x14))[0] == (modelo.ALTO << 16) | modelo.ANCHO
    assert (await m.lee(0x18))[0] == modelo.D
    assert (await m.lee(0x1C))[1] == SLVERR
    assert (await m.escribe(0x1C, 0))[0] == SLVERR
    # media imagen, reinicio y una imagen entera: sale bien la imagen entera
    izq, der, _ = modelo.sad.escena(sigma=4)
    ent = modelo.entrada(izq, der)
    dut.m_axis_tready.value = 1
    for x in ent[:500]:
        dut.s_axis_tvalid.value = 1
        dut.s_axis_tdata.value = x
        await RisingEdge(dut.clk)
    dut.s_axis_tvalid.value = 0
    for _ in range(20):                      # se vacía lo que iba por dentro
        await RisingEdge(dut.clk)
    assert (await m.escribe(0x04, 1))[0] == OKAY
    await flujo(dut, ent, modelo.palabras(izq, der), 1.0, 1.0, 3)
