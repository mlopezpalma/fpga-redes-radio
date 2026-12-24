"""Banco de la solución 53.9: la ReLU recortada, bit a bit contra modelo.py.

- red_53a: la red de 53a con techo 255 da las mismas clases y logits que 53a (20 imágenes);
- recortada: la misma red con techo 63 en la capa oculta, contra el modelo (20 imágenes);
- aleatoria: seis redes al azar con techos al azar (semilla 9).
"""
import random

import cocotb
import numpy as np

import modelo
import redes
from comun import MemoriaExterna, arranca, compara, configura


async def prepara(dut, capas, mem):
    prog = modelo.compila(capas)
    mem.programa(prog["memoria"])
    await configura(dut, prog)


@cocotb.test()
async def red_53a(dut):
    X, _ = redes.mnist("test")
    capas = redes.red_53a()
    await arranca(dut)
    mem = MemoriaExterna(dut, 8)
    await prepara(dut, capas, mem)
    salida = await compara(dut, capas, X[:20], mem)
    c52 = redes.MODELO_52A.inferencia(X[:20], redes.D52 / "rtl")[0]
    assert [c for c, _, _ in salida] == list(c52)


@cocotb.test()
async def recortada(dut):
    X, _ = redes.mnist("test")
    capas = redes.red_53a()
    capas[0]["techo"] = 63
    await arranca(dut)
    mem = MemoriaExterna(dut, 8)
    await prepara(dut, capas, mem)
    await compara(dut, capas, X[:20], mem)


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(9)
    await arranca(dut)
    mem = MemoriaExterna(dut, 1, 1, pacepta=0.7, rng=rng)
    for _ in range(6):
        capas, n = [], rng.randrange(1, 120)
        nl = rng.randrange(1, 4)
        for l in range(nl):
            ult = l == nl - 1
            m = rng.randrange(1, 17) if ult else rng.randrange(1, 40)
            capas.append({"W": np.array([[rng.randrange(-127, 128) for _ in range(n)] for _ in range(m)]),
                          "b": np.array([rng.randrange(-1 << 14, 1 << 14) for _ in range(m)]),
                          "S": 0 if ult else rng.randrange(0, 12), "ult": ult, "techo": rng.randrange(256)})
            n = m
        mem.mem.L, mem.mem.cada = rng.randrange(1, 30), rng.randrange(1, 3)
        await prepara(dut, capas, mem)
        n0 = np.shape(capas[0]["W"])[1]
        X = np.array([[rng.randrange(256) for _ in range(n0)] for _ in range(2)])
        await compara(dut, capas, X, mem, rng, hueco=0.3)
