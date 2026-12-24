"""Banco cocotb de 13a-axi-lite: el maestro de maestro.py contra el modelo de modelo.py, bit a bit."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

import modelo
from maestro import MaestroAxiLite

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, p=1.0, q=1.0, semilla=13):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroAxiLite(dut, p, q, semilla)
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    return m


async def lee_y_compara(m, ref, direccion):
    dato, resp, _ = await m.lee(direccion)
    esperado = ref.lee(direccion)
    assert (dato, resp) == esperado, f"lectura 0x{direccion:02x}: {dato:#x},{resp} != {esperado}"


@cocotb.test()
async def identificador(dut):
    """ID y la dirección sin registro (SLVERR en lectura y en escritura)."""
    m, ref = await arranca(dut), modelo.Periferico()
    await lee_y_compara(m, ref, 0x00)
    await lee_y_compara(m, ref, 0x1C)
    resp, _ = await m.escribe(0x1C, 0x1234)
    assert resp == modelo.SLVERR


@cocotb.test()
async def bytes_con_strobe(dut):
    """WSTRB: solo cambian los bytes habilitados."""
    m, ref = await arranca(dut), modelo.Periferico()
    for strb in range(16):
        for d in (0x08, 0x0C):
            dato = 0x1111_1111 * (strb + 1) & 0xFFFF_FFFF
            assert (await m.escribe(d, dato, strb))[0] == ref.escribe(d, dato, strb)
            await lee_y_compara(m, ref, d)


@cocotb.test()
async def orden_de_canales(dut):
    """AW antes que W, W antes que AW y los dos a la vez: la norma no impone orden."""
    m, ref = await arranca(dut), modelo.Periferico()
    for k, (raw, rw) in enumerate([(0, 0), (0, 4), (4, 0), (1, 3), (6, 1)]):
        dato = 0xA5A5_0000 + k
        await m.escribe(0x08, dato, retraso_aw=raw, retraso_w=rw)
        ref.escribe(0x08, dato)
        await lee_y_compara(m, ref, 0x08)


@cocotb.test()
async def multiplica_acumula(dut):
    """A·B con signo, 300 acumulaciones y borrado."""
    m, ref = await arranca(dut), modelo.Periferico()
    rng = random.Random(1300)
    for _ in range(300):
        a, b = rng.randrange(1 << 32), rng.randrange(1 << 32)
        for d, v in ((0x08, a), (0x0C, b), (0x04, 1)):
            await m.escribe(d, v)
            ref.escribe(d, v)
        await lee_y_compara(m, ref, 0x10)
    for d in (0x14, 0x18):
        await lee_y_compara(m, ref, d)
    await m.escribe(0x04, 2)
    ref.escribe(0x04, 2)
    for d in (0x14, 0x18):
        await lee_y_compara(m, ref, d)


@cocotb.test()
async def aleatoria(dut):
    """3000 transacciones al azar (semilla 13) con VALID retrasados y READY que bajan."""
    m, ref = await arranca(dut, p=0.6, q=0.5, semilla=13), modelo.Periferico()
    rng = random.Random(13)
    for _ in range(3000):
        d = rng.randrange(8) * 4
        if rng.random() < 0.5:
            dato, strb = rng.randrange(1 << 32), rng.randrange(16)
            if d == 0x04:
                dato &= 3
            resp, _ = await m.escribe(d, dato, strb)
            assert resp == ref.escribe(d, dato, strb)
        else:
            await lee_y_compara(m, ref, d)


@cocotb.test()
async def caudal(dut):
    """Ciclos por transacción con un maestro que nunca espera y con READY al 50 %; deja la traza."""
    m, ref = await arranca(dut), modelo.Periferico()
    t = Traza(dut, ["rst", "s_axi_awvalid", "s_axi_awready", "s_axi_wvalid", "s_axi_wready",
                    "s_axi_bvalid", "s_axi_bready", "s_axi_arvalid", "s_axi_arready",
                    "s_axi_rvalid", "s_axi_rready", "s_axi_rdata"], "13a-axi-lite")
    captura = cocotb.start_soon(t.captura(14))
    for _ in range(2):
        await RisingEdge(dut.clk)
    _, ce = await m.escribe(0x08, 0x0000_0003)
    _, ce2 = await m.escribe(0x0C, 0x0000_0005)
    dato, _, cl = await m.lee(0x10)
    await captura
    await RisingEdge(dut.clk)   # sale de la fase de solo lectura
    t.guarda()
    assert dato == 15
    assert (ce, ce2, cl) == (modelo.CICLOS_ESCRITURA, modelo.CICLOS_ESCRITURA, modelo.CICLOS_LECTURA)
    # medida con READY de B y R al azar (q = 0,5) y VALID sin retraso
    res = {"ciclos_escritura": ce, "ciclos_lectura": cl}
    for q in (0.25, 0.5, 0.75, 1.0):
        m.q = q
        tot_e = tot_l = 0
        for k in range(400):
            tot_e += (await m.escribe(0x08, k))[1]
            tot_l += (await m.lee(0x08))[2]
        res[f"q{q}"] = {"escritura": tot_e / 400, "lectura": tot_l / 400}
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        (REPO / "evidencia" / "13a-caudal.json").write_text(json.dumps(res, indent=1) + "\n")
