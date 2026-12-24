"""Banco cocotb de 59c-modulaciones: clase y logit bit a bit contra modelo.py, y la precisión frente
a la SNR medida en la FPGA simulada con los 19 600 bloques de prueba (evidencia/59-modulaciones.json)."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
from cocotb.utils import get_sim_time

import modelo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

ICARUS = os.environ.get("BANCO_SIM", "icarus") == "icarus"
PRUEBA = np.load(Path(__file__).resolve().parent / "prueba.npz")


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent_x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


async def clasifica(dut, x, rng=None, hueco=0.0):
    await ReadOnly()
    assert int(dut.listo.value) == 1, "la red no está lista"
    await RisingEdge(dut.clk)
    t0 = get_sim_time("ns")
    for v in x:
        while rng is not None and rng.random() < hueco:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value = 1
        dut.ent_x.value = int(v)
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    await RisingEdge(dut.val_sal)
    await ReadOnly()
    r = (int(dut.clase.value), int(dut.punt.value), round((get_sim_time("ns") - t0) / 10))
    await RisingEdge(dut.clk)
    return r


async def compara(dut, X, rng=None, hueco=0.0):
    clase, y3, _ = modelo.inferencia(X)
    sal = []
    for k, x in enumerate(X):
        c, p, ciclos = await clasifica(dut, x, rng, hueco)
        ref = (int(clase[k]), int(y3[k, clase[k]]))
        assert (c, p) == ref, f"bloque {k}: ({c}, {p}) y el modelo {ref}"
        sal.append((c, ciclos))
    return sal


@cocotb.test()
async def extremos(dut):
    """Rasgos a 0, a 255, en su cero (128) y alternos: saturaciones y ReLU."""
    X = np.array([[0] * 28, [255] * 28, [128] * 28, [0, 255] * 14, [255, 0] * 14], np.int64)
    await arranca(dut)
    if ICARUS:
        t = Traza(dut, ["rst", "ent_val", "listo", "est", "capa", "q", "i", "vs", "val_sal", "clase"],
                  "59c-red-mod")
        cap = cocotb.start_soon(t.captura(modelo.ciclos() + 20))
        await compara(dut, X[:1])
        await cap
        t.guarda()
        await RisingEdge(dut.clk)
    await compara(dut, X)


@cocotb.test()
async def aleatoria(dut):
    """Doscientos bloques de rasgos al azar (semilla 53) con un 30 % de ciclos sin dato."""
    rng = random.Random(53)
    X = np.array([[rng.randrange(256) for _ in range(28)] for _ in range(200)], np.int64)
    await arranca(dut)
    await compara(dut, X, rng, hueco=0.3)


@cocotb.test()
async def prueba_snr(dut):
    """Los 2800 bloques de prueba de cada SNR, de -10 a 20 dB: bit a bit y precisión medida."""
    X, y, snr = PRUEBA["X"].astype(np.int64), PRUEBA["y"], PRUEBA["snr"]
    if os.environ.get("BANCO_RAPIDO"):
        X, y, snr = X[::50], y[::50], snr[::50]
    await arranca(dut)
    sal = await compara(dut, X)
    c = np.array([s[0] for s in sal])
    if ICARUS and not os.environ.get("BANCO_RAPIDO"):
        res = {"n": int(len(y)), "ciclos": int(max(s[1] for s in sal)), "por_snr": {}}
        for s in sorted(set(snr.tolist())):
            i = snr == s
            res["por_snr"][str(int(s))] = {"n": int(i.sum()), "aciertos": int(np.sum(c[i] == y[i]))}
        (REPO / "evidencia" / "59-modulaciones.json").write_text(json.dumps(res) + "\n")
