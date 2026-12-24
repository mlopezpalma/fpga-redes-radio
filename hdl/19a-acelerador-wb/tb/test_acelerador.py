"""Banco cocotb de 19a-acelerador-wb: un maestro Wishbone clásico contra modelo.py, bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

import modelo
from maestro_wb import MaestroWb

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, hueco=0.0, semilla=19, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroWb(dut, hueco, semilla)
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    return m, modelo.Acelerador()


async def escribe(m, ref, adr, dato, sel=0xF):
    ciclos = await m.escribe(adr, dato, sel)
    ref.escribe(adr, dato, sel)
    assert ciclos <= 2, f"el ack de la escritura llega en {ciclos} ciclos"


async def compara(m, ref, adr):
    v = await m.lee(adr)
    assert v == ref.lee(adr), f"registro {adr}: {v:#010x} != {ref.lee(adr):#010x}"


@cocotb.test()
async def identificador(dut):
    """ID, valores tras el reset y registros que se leen como cero."""
    m, ref = await arranca(dut)
    for adr in range(8):
        await compara(m, ref, adr)


@cocotb.test()
async def extremos(dut):
    """Productos en los bordes del int8: −128·−128, −128·127 y ceros."""
    m, ref = await arranca(dut)
    casos = [(0x80808080, 0x80808080), (0x80808080, 0x7F7F7F7F), (0x7F7F7F7F, 0x7F7F7F7F),
             (0x01FF0080, 0xFF01807F), (0, 0x12345678)]
    for a, b in casos:
        await escribe(m, ref, 2, a)
        await escribe(m, ref, 3, b)
        for adr in (2, 3, 4, 5, 7):
            await compara(m, ref, adr)
    await escribe(m, ref, 1, 1)                       # borrar
    await compara(m, ref, 4)
    await compara(m, ref, 5)


@cocotb.test()
async def carriles_sueltos(dut):
    """wb_sel_i escribe un solo carril de A o de B; DESPL solo con el byte 0."""
    m, ref = await arranca(dut)
    await escribe(m, ref, 2, 0x11223344)
    await escribe(m, ref, 2, 0xAABBCCDD, sel=0b0100)
    await compara(m, ref, 2)
    await escribe(m, ref, 3, 0x05060708, sel=0b1001)
    await compara(m, ref, 3)
    await compara(m, ref, 4)
    await escribe(m, ref, 6, 0x1F, sel=0b0010)        # sin el byte 0: no cambia
    await compara(m, ref, 6)
    await escribe(m, ref, 1, 1, sel=0b0010)           # sin el byte 0: no borra
    await compara(m, ref, 4)


@cocotb.test()
async def relu(dut):
    """RES = min(max(ACC >>> DESPL, 0), 127) con ACC positivo, negativo y grande."""
    m, ref = await arranca(dut)
    await escribe(m, ref, 2, 0x7F7F7F7F)
    for b, despl in [(0x7F7F7F7F, 0), (0x7F7F7F7F, 7), (0x7F7F7F7F, 9), (0x80808080, 3),
                     (0x80808080, 31), (0x01010101, 10), (0x7F7F7F7F, 31)]:
        await escribe(m, ref, 3, b)
        await escribe(m, ref, 6, despl)
        await compara(m, ref, 7)
        await compara(m, ref, 4)


@cocotb.test()
async def aleatoria(dut):
    """3000 accesos al azar (semilla 19), con huecos entre ellos, contra el modelo."""
    m, ref = await arranca(dut, hueco=0.3)
    rng = random.Random(19)
    for _ in range(3000):
        adr = rng.randrange(8)
        if rng.random() < 0.55:
            dato = rng.getrandbits(32)
            if adr == 1:
                dato &= 1 if rng.random() < 0.05 else 0
            await escribe(m, ref, adr, dato, rng.choice([0xF, 0xF, 0xF, rng.randrange(16)]))
        else:
            await compara(m, ref, adr)
    for adr in range(8):
        await compara(m, ref, adr)


@cocotb.test()
async def vector(dut):
    """Producto escalar de 64 int8 al azar, como lo hará la CPU, y traza de un acceso."""
    t = Traza(dut, ["rst", "wb_cyc_i", "wb_stb_i", "wb_we_i", "wb_adr_i", "wb_dat_i", "wb_ack_o",
                    "wb_dat_o", "p_val", "acc"], "19a-acelerador-bus")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(30))
    m, ref = await arranca(dut, reloj=False)
    rng = random.Random(1919)
    x = [rng.randrange(-128, 128) for _ in range(64)]
    w = [rng.randrange(-128, 128) for _ in range(64)]
    for pa, pb in zip(modelo.empaqueta(x), modelo.empaqueta(w)):
        await escribe(m, ref, 2, pa)
        await escribe(m, ref, 3, pb)
        if pa == modelo.empaqueta(x)[0]:
            await compara(m, ref, 4)
    v = await m.lee(4)
    assert modelo.con_signo(v) == modelo.producto_escalar(x, w)
    await compara(m, ref, 5)
    await captura
    t.guarda()
