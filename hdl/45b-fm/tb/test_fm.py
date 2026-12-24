"""Banco de 45b-fm: bit a bit contra modelo.fm(), y la física del discriminador."""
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


async def arranca(dut, reloj=True):
    if reloj:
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
                rec.append((dut.frec.value.to_signed(), dut.audio.value.to_signed(),
                            dut.modulo.value.to_signed()))
    tarea = cocotb.start_soon(recoge())
    for i, q in muestras:
        while rng and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.i_ent.value, dut.q_ent.value, dut.val_ent.value = i & M, q & M, 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    await RisingEdge(dut.clk)          # sale de la fase ReadOnly
    return rec


def fm_iq(n, fs, fm, desv, a=20000, f0=0.0, fase=0.3):
    """Señal FM compleja: tono fm, desviación desv, portadora desplazada f0."""
    out, th = [], fase
    for k in range(n):
        th += 2 * math.pi * (f0 + desv * math.cos(2 * math.pi * fm * k / fs)) / fs
        out.append((round(a * math.cos(th)), round(a * math.sin(th))))
    return out


@cocotb.test()
async def portadoras(dut):
    """Portadoras puras de −110 a 110 kHz: frec = 2^W·f/fs a ±3 LSB."""
    await arranca(dut)
    fs = modelo.FS
    for f in (-110e3, -75e3, -1e3, 0.0, 19e3, 75e3, 110e3):
        muestras = fm_iq(64, fs, 0, 0, f0=f)
        rec = await flujo(dut, muestras)
        assert rec == modelo.fm(muestras), f
        ideal = f / fs * (1 << W)
        for d, _, _ in rec[2:]:
            assert abs(d - ideal) <= 3, (f, d, ideal)
        await arranca(dut, reloj=False)


@cocotb.test()
async def tono_fm(dut):
    """Tono de 3 kHz con 75 kHz de desviación: deja la traza de la figura."""
    await arranca(dut)
    muestras = fm_iq(1200, modelo.FS, 3000, 75e3)
    t = Traza(dut, ["rst", "val_ent", "i_ent:s", "q_ent:s", "val_sal", "frec:s", "audio:s"],
              "45b-fm-tono")
    captura = cocotb.start_soon(t.captura(140))
    for _ in range(2):
        await RisingEdge(dut.clk)
    rec = await flujo(dut, muestras)
    await captura
    t.guarda()
    assert rec == modelo.fm(muestras)
    entra, sale = t.datos["val_ent"].index(1), t.datos["val_sal"].index(1)
    assert sale - entra == modelo.latencia(), f"latencia {sale - entra}"


@cocotb.test()
async def aleatoria(dut):
    """2000 muestras al azar (semilla 40) con un 20 % de ciclos sin muestra."""
    await arranca(dut)
    rng = random.Random(40)
    lim = 1 << (W - 1)
    muestras = [(rng.randrange(-lim, lim), rng.randrange(-lim, lim)) for _ in range(2000)]
    rec = await flujo(dut, muestras, huecos=0.2, rng=rng)
    assert rec == modelo.fm(muestras)
