"""Banco cocotb de captura: un modelo de la cámara da los bytes y cada ciclo se compara con modelo.captura()."""
import importlib.util
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[2] / "33a-sobel" / "modelo.py")
M28A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M28A)


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 42, unit="ns").start())   # PCLK de 24 MHz
    dut.vsync.value = 0
    dut.href.value = 0
    dut.d.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def monitor(dut, n, out):
    for _ in range(n):
        await RisingEdge(dut.clk)
        await ReadOnly()
        v = int(dut.val.value)
        out.append((v, int(dut.sof.value), dut.pix.value.to_unsigned() if v else None))


async def compara(dut, ciclos, traza=None):
    ref = modelo.captura(ciclos)
    out = []
    tarea = cocotb.start_soon(monitor(dut, len(ciclos), out))
    for vs, hr, d in ciclos:
        dut.vsync.value, dut.href.value, dut.d.value = vs, hr, d
        await RisingEdge(dut.clk)
    await tarea
    malos = [k for k, (o, r) in enumerate(zip(out, ref))
             if o[0] != r[0] or (r[0] and (o[1], o[2]) != (r[1], r[2]))]
    assert not malos, f"{len(malos)} ciclos distintos del modelo; el primero, {malos[0]}"
    pix = [o[2] for o in out if o[0]]
    return pix, [k for k, o in enumerate(o for o in out if o[0]) if o[1]]


@cocotb.test()
async def foto_qqvga(dut):
    """La foto de 33a (160 × 120, QQVGA) como luminancia: sale entera y en orden."""
    img = M28A.lee_pgm()
    await arranca(dut)
    pix, sofs = await compara(dut, modelo.camara(img))
    assert pix == [p for fila in img for p in fila]
    assert sofs == [0]


@cocotb.test()
async def tres_imagenes_aleatorias(dut):
    """Tres imágenes aleatorias de 24 × 6 seguidas (semilla 28): un sof por imagen."""
    rng = random.Random(28)
    ciclos, todas = [], []
    for k in range(3):
        img = [[rng.randrange(256) for _ in range(24)] for _ in range(6)]
        ciclos += modelo.camara(img, borde_h=rng.randrange(2, 12, 2), semilla=k)
        todas += [p for fila in img for p in fila]
    await arranca(dut)
    pix, sofs = await compara(dut, ciclos)
    assert pix == todas
    assert sofs == [0, 144, 288]


@cocotb.test()
async def traza_inicio(dut):
    """Traza del principio de la primera línea: U Y V Y y la latencia de 2 ciclos."""
    img = [[0x10 + 0x11 * x for x in range(8)] for _ in range(2)]
    t = Traza(dut, ["vsync", "href", "d", "val", "sof", "pix"], "33c-captura-inicio") \
        if os.environ.get("BANCO_SIM") == "icarus" else None
    await arranca(dut)
    ciclos = modelo.camara(img, borde_h=4, lineas_vs=1, lineas_antes=1, lineas_despues=0)
    if t:
        cap = cocotb.start_soon(t.captura(len(ciclos)))
    await compara(dut, ciclos)
    if t:
        await cap
        t.guarda()
