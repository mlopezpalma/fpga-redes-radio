"""Banco cocotb de 54a-motor-red: el mismo RTL ejecuta dos redes, bit a bit contra modelo.py.

- red_53a: la red 784-32-10 del capítulo 53 con sus mismos pesos; clases y logits iguales a los de
  53a (su modelo.py) en 100 imágenes de prueba de MNIST, y la traza del diagrama de tiempos.
- latencias_53a y latencias_grande: los ciclos de una imagen con varias latencias y ritmos de la
  memoria de pesos, iguales a los del modelo de tiempos (modelo.ciclos); evidencia/54-ciclos.json.
- red_grande: la 784-256-128-10 de entrena.py, que no cabe en la BRAM, con 40 imágenes; solo se han
  cambiado los descriptores, los sesgos y la memoria de pesos.
- aleatoria: redes de forma, pesos, sesgos y desplazamientos al azar (semilla 53), con huecos en la
  entrada, latencias al azar y una memoria que acepta las peticiones el 70 % de las veces.
"""
import json
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.triggers import ReadOnly, RisingEdge

import modelo
import redes
from comun import ICARUS, MemoriaExterna, arranca, compara, configura

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

EVI = REPO / "evidencia"
SENALES = ["ent_val", "listo", "est", "d", "q", "i", "mem_pide", "mem_dir", "mem_val", "espera",
           "reservado", "fin", "val_sal", "clase"]


async def prepara(dut, capas, latencia=1, cada=1):
    prog = modelo.compila(capas)
    mem = MemoriaExterna(dut, latencia, cada)
    mem.programa(prog["memoria"])
    await configura(dut, prog)
    return mem


def _guarda(nombre, filas):
    if not ICARUS:
        return
    f = EVI / "54-ciclos.json"
    d = json.loads(f.read_text()) if f.exists() else {}
    d[nombre] = filas
    f.write_text(json.dumps(d, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


async def barrido(dut, capas, x, casos):
    """Una entrada para cada (latencia, cada): ciclos y burbujas iguales al modelo de tiempos."""
    mem = await prepara(dut, capas)
    filas = []
    for L, cada in casos:
        mem.programa(mem.mem.pal, L, cada)
        (c, ci, bu), = await compara(dut, capas, x[None, :], mem)
        esperado = modelo.ciclos(modelo.forma(capas), L, cada)
        assert (ci, bu) == esperado, f"L = {L}, cada = {cada}: ({ci}, {bu}) y el modelo {esperado}"
        filas.append({"latencia": L, "cada": cada, "ciclos": ci, "burbujas": bu})
    return filas, mem


@cocotb.test()
async def red_53a(dut):
    """La red de 53a con sus mismos pesos: clases y logits iguales a los de 53a; traza de la primera."""
    X, y = redes.mnist("test")
    capas = redes.red_53a()
    await arranca(dut)
    mem = await prepara(dut, capas)
    if ICARUS:
        t = Traza(dut, SENALES, "54a-motor-53a")
        captura = cocotb.start_soon(t.captura(3500))
        await compara(dut, capas, X[:1], mem)
        await captura
        t.guarda()
        await RisingEdge(dut.clk)
    n = 100
    clase52, punt52, _, _ = redes.MODELO_52A.inferencia(X[:n], redes.D52 / "rtl")
    salida = await compara(dut, capas, X[:n], mem)
    assert [c for c, _, _ in salida] == list(clase52), "clases distintas de las de 53a"
    assert all(ci == modelo.ciclos(modelo.forma(capas))[0] for _, ci, _ in salida)
    if ICARUS:
        _guarda("red_53a", {"imagenes": n, "aciertos": int(np.sum(np.array([c for c, _, _ in salida]) == y[:n])),
                            "iguales_a_53a": n, "ciclos": salida[0][1]})


@cocotb.test()
async def latencias_53a(dut):
    """Ciclos de la red de 53a frente a la latencia (una palabra por ciclo) y al ritmo de la memoria."""
    X, _ = redes.mnist("test")
    await arranca(dut)
    casos = [(L, 1) for L in (1, 8, 16, 32, 48, 64, 96, 128, 192, 256)] + [(1, 2), (1, 4), (32, 2), (64, 4)]
    filas, _ = await barrido(dut, redes.red_53a(), X[0], casos)
    _guarda("latencias_53a", filas)


@cocotb.test()
async def latencias_grande(dut):
    """Ciclos de la red grande frente a la latencia; la traza del paso de la capa 1 a la 2 con L = 64."""
    X, _ = redes.mnist("test")
    capas = redes.red_grande()
    await arranca(dut)
    casos = [(L, 1) for L in (1, 16, 32, 64, 128, 256)] + [(1, 2), (1, 4)]
    filas, mem = await barrido(dut, capas, X[0], casos)
    _guarda("latencias_grande", filas)
    if ICARUS:                                   # traza con L = 64, alrededor del paso de capa
        mem.programa(mem.mem.pal, 64, 1)
        t = Traza(dut, SENALES, "54a-motor-grande-l64")
        async def tarde():                       # empieza 40 términos antes del final de la capa 1
            while True:
                await RisingEdge(dut.clk)
                await ReadOnly()
                if int(dut.d.value) == 0 and int(dut.q.value) == 31 and int(dut.i.value) >= 784 - 40:
                    break
            await t.captura(240)
        captura = cocotb.start_soon(tarde())
        await compara(dut, capas, X[:1], mem)
        await captura
        t.guarda()


@cocotb.test()
async def red_grande(dut):
    """La red 784-256-128-10 por el mismo RTL: 40 imágenes bit a bit, con L = 32."""
    X, y = redes.mnist("test")
    capas = redes.red_grande()
    n = 40 if ICARUS else 10
    await arranca(dut)
    mem = await prepara(dut, capas, 32, 1)
    salida = await compara(dut, capas, X[:n], mem)
    if ICARUS:
        _guarda("red_grande", {"imagenes": n, "aciertos": int(np.sum(np.array([c for c, _, _ in salida]) == y[:n])),
                               "ciclos": salida[0][1], "latencia": 32})


def red_al_azar(rng):
    capas, n = [], rng.randrange(1, 200)
    for l in range(rng.randrange(1, 5)):
        ult = l == 3 or rng.random() < 0.3
        m = rng.randrange(1, 17) if ult else rng.randrange(1, 48)
        S = rng.randrange(0, 13)
        W = np.array([[rng.randrange(-127, 128) for _ in range(n)] for _ in range(m)], np.int64)
        b = np.array([rng.randrange(-1 << 15, 1 << 15) for _ in range(m)], np.int64)
        capas.append({"W": W, "b": b, "S": 0 if ult else S, "ult": ult})
        if ult:
            return capas
        n = m
    capas[-1]["ult"], capas[-1]["S"] = True, 0
    if np.shape(capas[-1]["W"])[0] > modelo.NZ:
        capas[-1]["W"], capas[-1]["b"] = capas[-1]["W"][:modelo.NZ], capas[-1]["b"][:modelo.NZ]
    return capas


@cocotb.test()
async def aleatoria(dut):
    """Ocho redes al azar (semilla 53), dos entradas cada una, con huecos y aceptación del 70 %."""
    rng = random.Random(53)
    await arranca(dut)
    mem = MemoriaExterna(dut, 1, 1, pacepta=0.7, rng=rng)
    for _ in range(8):
        capas = red_al_azar(rng)
        prog = modelo.compila(capas)
        mem.programa(prog["memoria"], rng.randrange(1, 40), rng.randrange(1, 4))
        await configura(dut, prog)
        n0 = np.shape(capas[0]["W"])[1]
        X = np.array([[rng.randrange(256) for _ in range(n0)] for _ in range(2)], np.int64)
        await compara(dut, capas, X, mem, rng, hueco=0.3)
