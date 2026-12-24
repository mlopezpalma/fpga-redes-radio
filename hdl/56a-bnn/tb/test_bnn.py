"""Banco cocotb de 56a-bnn: clase y puntuación de cada imagen, bit a bit con modelo.py."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

DISENO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(DISENO.parents[1] / "herramientas"))
sys.path.append(str(DISENO.parent / "53a-mlp-mnist"))
from traza import Traza  # noqa: E402
import mnist  # noqa: E402  (los datos de 53a)

RED = modelo.cargar()


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent_dato.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


async def clasifica(dut, x, rng=None):
    """Manda una imagen (con huecos al azar si hay rng) y devuelve (clase, punt, ciclos)."""
    while not int(dut.listo.value):
        await RisingEdge(dut.clk)
    for p in modelo.palabras_imagen(x):
        while rng is not None and rng.random() < 0.2:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value = 1
        dut.ent_dato.value = p
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    ciclos = 0
    while True:
        await ReadOnly()
        if int(dut.val_sal.value):
            break
        await RisingEdge(dut.clk)
        ciclos += 1
    r = int(dut.clase.value), int(dut.punt.value), ciclos
    await RisingEdge(dut.clk)
    return r


async def compara(dut, X, rng=None):
    clase, punt, _, _ = modelo.red(X, *RED)
    errores = 0
    for n, x in enumerate(X):
        c, p, ciclos = await clasifica(dut, x, rng)
        assert ciclos == modelo.ciclos(), f"latencia {ciclos}, el modelo dice {modelo.ciclos()}"
        if (c, p) != (int(clase[n]), int(punt[n])):
            errores += 1
            dut._log.error(f"imagen {n}: ({c}, {p}) y el modelo da ({clase[n]}, {punt[n]})")
    assert errores == 0, f"{errores} imágenes distintas del modelo"


@cocotb.test()
async def digitos(dut):
    """Las 100 primeras imágenes de prueba de MNIST, seguidas."""
    await arranca(dut)
    X, _ = mnist.cargar("test")
    await compara(dut, X[:100])


@cocotb.test()
async def aleatoria(dut):
    """30 imágenes de píxeles al azar (semilla 50) y huecos al azar en la entrada."""
    await arranca(dut)
    rng = random.Random(50)
    X = np.array([[rng.randrange(256) for _ in range(modelo.N0)] for _ in range(30)])
    await compara(dut, X, rng)


@cocotb.test()
async def extremos(dut):
    """Imagen toda negra, toda blanca y en damero: contadores en 0 y en N0."""
    await arranca(dut)
    X = np.array([np.zeros(784), np.full(784, 255), (np.arange(784) % 2) * 255])
    await compara(dut, X.astype(int))


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: fin de la capa 1 y paso a la capa 2."""
    await arranca(dut)
    X, _ = mnist.cargar("test")
    if "icarus" not in cocotb.SIM_NAME.lower():     # la traza sale de Icarus
        await compara(dut, X[:1])
        return
    t = Traza(dut, ["ent_val", "listo", "est", "c", "q", "dir", "v1", "pri1", "ult1",
                    "v2", "val_sal", "clase", "punt"], "56a-bnn-imagen")
    captura = cocotb.start_soon(t.captura(98 + modelo.ciclos() + 6))
    await compara(dut, X[:1])
    await captura
    t.guarda()
