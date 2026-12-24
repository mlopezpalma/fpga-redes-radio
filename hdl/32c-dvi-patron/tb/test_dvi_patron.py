"""Banco de 32c: compara los tres canales con el modelo en dos cuadros de cada
patrón, y decodifica la imagen como un monitor (figura 3-6 de DVI 1.0)."""
import json
import os
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import TRAZAS, Traza  # noqa: E402

NOMBRES = ["H_ACT", "H_FP", "H_SYNC", "H_BP", "V_ACT", "V_FP", "V_SYNC", "V_BP", "H_POL", "V_POL"]


async def corre(dut, sel, ciclos, reloj=True):
    p = {n: int(getattr(dut, n).value) for n in NOMBRES}
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.sel.value = 1, sel
    for _ in range(3):
        await FallingEdge(dut.clk)
    dut.rst.value = 0
    ref = modelo.salidas(ciclos, sel, **p)
    vistos = []
    for k in range(ciclos):
        if k:
            await FallingEdge(dut.clk)
        vistos.append((int(dut.tmds0.value), int(dut.tmds1.value), int(dut.tmds2.value)))
    errores = sum(a != b for a, b in zip(vistos, ref))
    assert errores == 0, f"sel = {sel}: {errores} ciclos distintos del modelo"
    return p, vistos


@cocotb.test()
async def cuatro_patrones(dut):
    """Dos cuadros de cada patrón: caracteres iguales al modelo e imagen igual al patrón."""
    imagenes = {}
    for sel in range(4):
        p = {n: int(getattr(dut, n).value) for n in NOMBRES}
        total = (p["H_ACT"] + p["H_FP"] + p["H_SYNC"] + p["H_BP"]) * \
                (p["V_ACT"] + p["V_FP"] + p["V_SYNC"] + p["V_BP"])
        p, vistos = await corre(dut, sel, 2 * total + 50, reloj=(sel == 0))
        img = modelo.imagen(vistos, p["H_ACT"], p["V_ACT"], p["V_POL"])
        assert len(img) == p["V_ACT"] and all(len(f) == p["H_ACT"] for f in img)
        for y, fila in enumerate(img):
            for x, rgb in enumerate(fila):
                assert rgb == modelo.color(sel, x, y, p["H_ACT"], p["V_ACT"]), (sel, x, y)
        imagenes[sel] = img
    if os.environ.get("BANCO_SIM", "icarus") == "icarus" and p["H_ACT"] >= 160:
        TRAZAS.mkdir(parents=True, exist_ok=True)
        (TRAZAS / "32c-dvi-patron-imagenes.json").write_text(
            json.dumps({"parametros": p, "imagenes": imagenes}) + "\n", encoding="utf-8")


@cocotb.test()
async def fin_de_linea(dut):
    """Traza para el diagrama de tiempos: final de la zona activa y sincronismo."""
    if os.environ.get("BANCO_SIM", "icarus") != "icarus":
        return
    h = int(dut.H_ACT.value)
    t = Traza(dut, ["rst", "de_t", "hs_t", "tmds0", "tmds1", "tmds2"], "32c-dvi-patron-linea")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(h + 60))
    await corre(dut, 0, h + 50, reloj=False)
    await captura
    t.guarda()
