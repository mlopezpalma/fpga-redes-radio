"""Banco de 32a: compara cada ciclo con el modelo y mide la temporización como
lo haría un monitor (periodos y anchos de los pulsos de sincronismo)."""
import os
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


def leer_parametros(dut):
    nombres = ["H_ACT", "H_FP", "H_SYNC", "H_BP", "V_ACT", "V_FP", "V_SYNC", "V_BP", "H_POL", "V_POL"]
    return {n: int(getattr(dut, n).value) for n in nombres}


async def compara(dut, ciclos, traza=None):
    p = leer_parametros(dut)
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    for _ in range(3):
        await FallingEdge(dut.clk)
    dut.rst.value = 0
    ref = modelo.salidas(ciclos, **p)
    errores, vistos = 0, []
    for k in range(ciclos):
        if k:
            await FallingEdge(dut.clk)
        s = (int(dut.hsync.value), int(dut.vsync.value), int(dut.de.value),
             int(dut.x.value), int(dut.y.value))
        errores += s != ref[k]
        vistos.append(s)
    assert errores == 0, f"{errores} ciclos distintos del modelo"
    return p, vistos


def flancos(serie, valor):
    """Índices en que la serie pasa a valer «valor»."""
    return [k for k in range(1, len(serie)) if serie[k] == valor and serie[k - 1] != valor]


async def cuadro(dut):
    """Dos cuadros enteros: periodos de línea y de cuadro y anchos de los pulsos."""
    p = leer_parametros(dut)
    ht = p["H_ACT"] + p["H_FP"] + p["H_SYNC"] + p["H_BP"]
    vt = p["V_ACT"] + p["V_FP"] + p["V_SYNC"] + p["V_BP"]
    _, s = await compara(dut, 2 * ht * vt + 10)
    hs = [x[0] for x in s]
    vs = [x[1] for x in s]
    de = [x[2] for x in s]
    sube = flancos(hs, p["H_POL"])
    baja = flancos(hs, 1 - p["H_POL"])
    assert {b - a for a, b in zip(sube, sube[1:])} == {ht}
    assert {b - a for a, b in zip(sube, baja[1:] if baja[0] < sube[0] else baja)} == {p["H_SYNC"]}
    vsube = flancos(vs, p["V_POL"])
    assert vsube[1] - vsube[0] == ht * vt
    assert sum(de[1:ht * vt + 1]) == p["H_ACT"] * p["V_ACT"]


@cocotb.test()
async def cuadro_completo(dut):
    await cuadro(dut)


@cocotb.test()
async def arranque(dut):
    """Traza del final de una línea: zona activa, pórticos y sincronismo."""
    if os.environ.get("BANCO_SIM", "icarus") != "icarus":
        return
    t = Traza(dut, ["rst", "de", "hsync", "vsync", "x", "y"], "32a-vga-timing-linea")
    captura = cocotb.start_soon(t.captura(int(dut.H_ACT.value) + 200))
    await compara(dut, int(dut.H_ACT.value) + 190)
    await captura
    t.guarda()
