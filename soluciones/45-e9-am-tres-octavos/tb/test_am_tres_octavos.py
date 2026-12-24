"""Banco del ejercicio 40.9: bit a bit contra modelo.am(), y la física de la envolvente."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
import modelo  # noqa: E402
from traza import Traza  # noqa: E402

W = modelo.W
M = (1 << W) - 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.val_ent.value = 1, 0
    dut.i_ent.value = dut.q_ent.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, muestras, huecos=0.0, rng=None):
    rec = []

    async def recoge():
        while len(rec) < len(muestras):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                rec.append((dut.env_sal.value.to_unsigned(), dut.audio.value.to_signed()))
    tarea = cocotb.start_soon(recoge())
    for i, q in muestras:
        while rng and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.i_ent.value, dut.q_ent.value, dut.val_ent.value = i & M, q & M, 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    return rec


@cocotb.test()
async def angulos(dut):
    """Radio fijo en toda la vuelta: la envolvente está entre 0,972·r y 1,068·r."""
    await arranca(dut)
    r = 20000
    muestras = [(round(r * math.cos(2 * math.pi * k / 256)), round(r * math.sin(2 * math.pi * k / 256)))
                for k in range(256)]
    muestras += [(-(1 << (W - 1)), -(1 << (W - 1))), ((1 << (W - 1)) - 1, 0)]
    rec = await flujo(dut, muestras)
    assert rec == modelo.am(muestras)
    for (i, q), (e, _) in zip(muestras[:256], rec):
        rho = math.hypot(i, q)
        assert modelo.COTA_INF * rho - 1 <= e <= modelo.COTA * rho + 1, (i, q, e)


@cocotb.test()
async def tono_am(dut):
    """Portadora AM con 300 Hz de desajuste y un tono: deja la traza de la figura."""
    await arranca(dut)
    fs, fm, df, m, a = 48000, 1000, 300, 0.5, 16000
    muestras = []
    for n in range(1500):
        amp = a * (1 + m * math.cos(2 * math.pi * fm * n / fs))
        th = 2 * math.pi * df * n / fs + 0.7
        muestras.append((round(amp * math.cos(th)), round(amp * math.sin(th))))
    t = Traza(dut, ["rst", "val_ent", "i_ent:s", "q_ent:s", "val_sal", "env_sal", "audio:s"], "45-e9-tono")
    captura = cocotb.start_soon(t.captura(120))
    for _ in range(2):
        await RisingEdge(dut.clk)
    rec = await flujo(dut, muestras)
    await captura
    t.guarda()
    assert rec == modelo.am(muestras)
    entra, sale = t.datos["val_ent"].index(1), t.datos["val_sal"].index(1)
    assert sale - entra == modelo.latencia(), f"latencia {sale - entra}"


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 40) con un 20 % de ciclos sin muestra."""
    await arranca(dut)
    rng = random.Random(40)
    lim = 1 << (W - 1)
    muestras = [(rng.randrange(-lim, lim), rng.randrange(-lim, lim)) for _ in range(3000)]
    rec = await flujo(dut, muestras, huecos=0.2, rng=rng)
    assert rec == modelo.am(muestras)
