"""Banco cocotb de 53a-mlp-mnist: cada clase y cada logit, bit a bit contra modelo.py.

La prueba «mnist_completo» pasa por la red simulada las 10 000 imágenes de prueba de MNIST
(con GHDL, las 1000 primeras) y guarda la precisión medida en evidencia/53-precision.json.
"""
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

import mnist
import modelo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

ICARUS = os.environ.get("BANCO_SIM", "icarus") == "icarus"


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent_dato.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


async def clasifica(dut, img, rng=None, hueco=0.0):
    """Manda una imagen (con ciclos sin dato si hueco > 0) y devuelve (clase, punt, ciclos)."""
    await ReadOnly()
    assert int(dut.listo.value) == 1, "la red no está lista"
    await RisingEdge(dut.clk)
    for pal in modelo.palabras_imagen(img):
        while rng is not None and rng.random() < hueco:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value = 1
        dut.ent_dato.value = pal
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    t0 = get_sim_time("ns")
    await RisingEdge(dut.val_sal)
    await ReadOnly()
    r = (int(dut.clase.value), dut.punt.value.to_signed(), round((get_sim_time("ns") - t0) / 10))
    await RisingEdge(dut.clk)
    return r


async def compara(dut, X, rng=None, hueco=0.0):
    clase, punt, _, _ = modelo.inferencia(X)
    salida = []
    for k, img in enumerate(X):
        c, p, ciclos = await clasifica(dut, img, rng, hueco)
        assert (c, p) == (clase[k], punt[k]), f"imagen {k}: ({c}, {p}) y el modelo ({clase[k]}, {punt[k]})"
        salida.append((c, ciclos))
    return salida


@cocotb.test()
async def primeras(dut):
    """Las diez primeras imágenes de prueba; la primera deja la traza del diagrama de tiempos."""
    X, _ = mnist.cargar("test")
    await arranca(dut)
    if ICARUS:
        t = Traza(dut, ["rst", "ent_val", "listo", "est", "q", "i", "fin", "val_sal", "clase"],
                  "53a-mlp-imagen")
        captura = cocotb.start_soon(t.captura(3500))
        await compara(dut, X[:1])
        await captura
        t.guarda()
        await RisingEdge(dut.clk)            # sale de la fase de solo lectura
    await compara(dut, X[:10])


@cocotb.test()
async def extremos(dut):
    """Imagen negra, blanca (todas las ReLU saturan) y tableros de ajedrez."""
    tablero = (np.indices((28, 28)).sum(0) % 2 * 255).reshape(-1)
    X = np.array([np.zeros(784), np.full(784, 255), tablero, 255 - tablero], np.int64)
    await arranca(dut)
    await compara(dut, X)


@cocotb.test()
async def aleatoria(dut):
    """Veinte imágenes de ruido con semilla 48 y un 30 % de ciclos sin dato en la entrada."""
    rng = random.Random(48)
    X = np.array([[rng.randrange(256) for _ in range(784)] for _ in range(20)], np.int64)
    await arranca(dut)
    await compara(dut, X, rng, hueco=0.3)


@cocotb.test()
async def mnist_completo(dut):
    """El conjunto de prueba completo por la red simulada: precisión medida en la FPGA simulada."""
    X, y = mnist.cargar("test")
    n = len(y) if ICARUS else 1000
    if os.environ.get("BANCO_RAPIDO"):        # comprobación rápida del banco, no la medida del libro
        n = 50
    await arranca(dut)
    salida = await compara(dut, X[:n])
    clase = np.array([c for c, _ in salida])
    conf = np.zeros((10, 10), int)
    for a, b in zip(y[:n], clase):
        conf[a, b] += 1
    if ICARUS:
        (REPO / "evidencia" / "53-precision.json").write_text(json.dumps({
            "imagenes": int(n), "aciertos": int(np.sum(clase == y[:n])),
            "precision": float(np.mean(clase == y[:n])), "iguales_al_modelo": int(n),
            "ciclos_por_imagen": sorted({ci for _, ci in salida}), "confusion": conf.tolist()},
            ensure_ascii=False) + "\n", encoding="utf-8")
