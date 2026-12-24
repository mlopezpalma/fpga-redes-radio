"""Banco cocotb de 59b-palabras: la red de 53a con los pesos de las palabras clave, bit a bit contra
modelo.py, y la precisión medida en la FPGA simulada (evidencia/59-palabras.json)."""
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
ICARUS = os.environ.get("BANCO_SIM", "icarus") == "icarus"
PRUEBA = np.load(Path(__file__).resolve().parent / "prueba.npz")


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent_dato.value = 0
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
    for pal in modelo.palabras(x):
        while rng is not None and rng.random() < hueco:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value = 1
        dut.ent_dato.value = pal
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    await RisingEdge(dut.val_sal)
    await ReadOnly()
    r = (int(dut.clase.value), dut.punt.value.to_signed(), round((get_sim_time("ns") - t0) / 10))
    await RisingEdge(dut.clk)
    return r


async def compara(dut, X, rng=None, hueco=0.0):
    clase, punt, _, _ = modelo.inferencia(X)
    sal = []
    for k, x in enumerate(X):
        c, p, ciclos = await clasifica(dut, x, rng, hueco)
        assert (c, p) == (clase[k], punt[k]), f"clip {k}: ({c}, {p}) y el modelo ({clase[k]}, {punt[k]})"
        sal.append((c, ciclos))
    return sal


@cocotb.test()
async def extremos(dut):
    """Espectrogramas nulo, saturado y en tablero: la ReLU a cero y la saturación de h."""
    t = (np.arange(384) % 2) * 255
    X = np.array([np.zeros(384), np.full(384, 255), t, 255 - t], np.int64)
    await arranca(dut)
    await compara(dut, X)


@cocotb.test()
async def aleatoria(dut):
    """Veinte espectrogramas al azar con semilla 53 y un 30 % de ciclos sin dato."""
    rng = random.Random(53)
    X = np.array([[rng.randrange(256) for _ in range(384)] for _ in range(20)], np.int64)
    await arranca(dut)
    await compara(dut, X, rng, hueco=0.3)


@cocotb.test()
async def palabras_prueba(dut):
    """Los clips de prueba (20 por clase a 0, 10 y 30 dB): bit a bit y precisión medida."""
    X, y, snr = PRUEBA["X"], PRUEBA["y"], PRUEBA["snr"]
    if not ICARUS or os.environ.get("BANCO_RAPIDO"):
        X, y, snr = X[::6], y[::6], snr[::6]
    await arranca(dut)
    sal = await compara(dut, X)
    c = np.array([s[0] for s in sal])
    if ICARUS and not os.environ.get("BANCO_RAPIDO"):
        res = {"n": int(len(y)), "ciclos": int(max(s[1] for s in sal)), "por_snr": {}}
        for s in sorted(set(snr.tolist())):
            i = snr == s
            res["por_snr"][str(int(s))] = {"n": int(i.sum()), "aciertos": int(np.sum(c[i] == y[i]))}
        (REPO / "evidencia" / "59-palabras.json").write_text(json.dumps(res) + "\n")
