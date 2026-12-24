"""Banco cocotb de 59d-anomalias: residuo, ángulo y clase de cada trama, bit a bit contra modelo.py, y la
exactitud medida en la FPGA simulada con las 60 secuencias de prueba (evidencia/59-anomalias.json)."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, ReadOnly, RisingEdge

import modelo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

ICARUS = os.environ.get("BANCO_SIM", "icarus") == "icarus"
PRUEBA = np.load(Path(__file__).resolve().parent / "prueba.npz")
SEP = 100            # ciclos entre muestras (el Kalman tarda menos de 90)


async def reinicia(dut):
    dut.val_ent.value = 0
    dut.w.value = 0
    dut.z.value = 0
    dut.rst.value = 1
    await ClockCycles(dut.clk, 3)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


async def vigila(dut, sen, lista, campos):
    while True:
        await RisingEdge(getattr(dut, sen))
        await ReadOnly()
        lista.append(tuple(getattr(dut, c).value.to_signed() if s else int(getattr(dut, c).value)
                           for c, s in campos))


async def ejecuta(dut, muestras):
    """Manda las muestras, una cada SEP ciclos; devuelve [(θ, r)] y [(clase, punt)]."""
    await reinicia(dut)
    pm, pt = [], []
    m1 = cocotb.start_soon(vigila(dut, "r_val", pm, [("theta", True), ("r", True)]))
    m2 = cocotb.start_soon(vigila(dut, "val_sal", pt, [("clase", False), ("punt", True)]))
    for w, z in muestras:
        dut.w.value = int(w)
        dut.z.value = int(z)
        dut.val_ent.value = 1
        await RisingEdge(dut.clk)
        dut.val_ent.value = 0
        await ClockCycles(dut.clk, SEP - 1)
    await ClockCycles(dut.clk, 2 * SEP)        # la red de la última trama
    m1.cancel()
    m2.cancel()
    return pm, pt


def compara(muestras, pm, pt):
    rm, rt = modelo.cadena(muestras, modelo.cargar_pesos())
    assert len(pm) == len(rm), f"{len(pm)} residuos y el modelo {len(rm)}"
    for k, (a, b) in enumerate(zip(pm, rm)):
        assert a == b, f"muestra {k}: (θ, r) = {a} y el modelo {b}"
    assert len(pt) == len(rt), f"{len(pt)} tramas y el modelo {len(rt)}"
    for k, (a, b) in enumerate(zip(pt, rt)):
        assert a == (b[1], b[2]), f"trama {k}: {a} y el modelo {(b[1], b[2])}"
    return [c for c, _ in pt]


@cocotb.test()
async def cuatro_clases(dut):
    """Una secuencia con tramas de las cuatro clases (semilla 53); deja la traza del residuo."""
    cocotb.start_soon(Clock(dut.clk, 20, unit="ns").start())
    c = [0, 1, 0, 2, 0, 1, 2, 3, 3]
    muestras = modelo.secuencia(c, np.random.default_rng(53))
    if ICARUS:
        t = Traza(dut, ["rst", "val_ent", "r_val", "r:s", "val_sal", "clase"], "59d-anomalias")
        cocotb.start_soon(t.captura(3 * SEP + 40))
    clases = compara(muestras, *await ejecuta(dut, muestras))
    assert clases == c, f"clases {clases}, esperadas {c}"
    if ICARUS:
        t.guarda()


@cocotb.test()
async def aleatoria(dut):
    """Cuatro tramas de muestras al azar en todo el rango (semilla 53): saturaciones del residuo."""
    cocotb.start_soon(Clock(dut.clk, 20, unit="ns").start())
    rng = random.Random(53)
    muestras = [(rng.randrange(-32768, 32768), rng.randrange(-(1 << 22), 1 << 22)) for _ in range(256)]
    compara(muestras, *await ejecuta(dut, muestras))


@cocotb.test()
async def prueba(dut):
    """Las 60 secuencias de prueba (1440 tramas): bit a bit y exactitud por clase."""
    cocotb.start_soon(Clock(dut.clk, 20, unit="ns").start())
    W, Z, Y = PRUEBA["w"], PRUEBA["z"], PRUEBA["y"]
    n = len(Y) if ICARUS and not os.environ.get("BANCO_RAPIDO") else 2
    conf = np.zeros((4, 4), int)
    for s in range(n):
        muestras = list(zip(W[s].tolist(), Z[s].tolist()))
        clases = compara(muestras, *await ejecuta(dut, muestras))
        for a, b in zip(Y[s], clases):
            conf[a, b] += 1
    if ICARUS and n == len(Y):
        (REPO / "evidencia" / "59-anomalias.json").write_text(json.dumps(
            {"tramas": int(conf.sum()), "aciertos": int(np.trace(conf)), "confusion": conf.tolist()}) + "\n")
