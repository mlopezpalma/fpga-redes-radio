"""Banco cocotb de la red de ordenación: el mismo para 10a, 10b, 10c y 10d.

N, W, la latencia y los valores extremos los da modelo.py de la carpeta.

Compara cada vector de salida con sorted() y comprueba que sale exactamente
LATENCIA ciclos después de entrar, con huecos en ent_val.
"""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

AQUI = Path(__file__).resolve()
sys.path.insert(0, str(AQUI.parents[1]))            # el modelo de 10a
sys.path.insert(0, str(AQUI.parents[3] / "herramientas"))
import modelo  # noqa: E402
from traza import Traza  # noqa: E402

N, W = modelo.N, modelo.W


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.ent_val.value = 0
    dut.ent.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recorre(dut, vectores, huecos=0.0, rng=None):
    """Mete los vectores (con huecos al azar) y comprueba cada salida."""
    assert len(dut.ent) == N * W, "N y W del modelo distintos del diseño"
    entradas, ciclo = {}, 0
    pend = list(vectores)
    salidas = 0
    while pend or entradas:
        if pend and not (rng and rng.random() < huecos):
            v = pend.pop(0)
            dut.ent.value = modelo.empaqueta(v)
            dut.ent_val.value = 1
            entradas[ciclo] = v
        else:
            dut.ent_val.value = 0
            dut.ent.value = rng.randrange(1 << (N * W)) if rng else 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        ciclo += 1
        origen = ciclo - modelo.LATENCIA      # vector que debe salir ahora
        esperado = origen in entradas
        assert int(dut.sal_val.value) == esperado, f"sal_val mal en {ciclo}"
        if esperado:
            v = entradas.pop(origen)
            got = modelo.desempaqueta(dut.sal.value.to_unsigned())
            assert got == modelo.ordena(v), f"{v} → {got}"
            salidas += 1
        await Timer(1, unit="ns")              # sale de ReadOnly
    assert salidas == len(vectores)


@cocotb.test()
async def dirigida(dut):
    """Ordenado, al revés, todos iguales, extremos y un solo distinto."""
    await arranca(dut)
    lo, hi = modelo.MINIMO, modelo.MAXIMO
    await recorre(dut, [list(range(N)), list(range(N))[::-1], [7] * N,
                        [hi, lo] * (N // 2), [lo] * (N - 1) + [hi],
                        [hi] + [lo] * (N - 1), [3, 1, 4, 1, 5, 9, 2, 6][:N]])


@cocotb.test()
async def cero_uno(dut):
    """Principio 0-1: las 2^N entradas binarias (0 y el máximo), seguidas."""
    await arranca(dut)
    lo, hi = modelo.MINIMO, modelo.MAXIMO
    await recorre(dut, [[hi if p >> i & 1 else lo for i in range(N)]
                        for p in range(1 << N)])


@cocotb.test()
async def aleatoria(dut):
    """3000 vectores al azar (semilla 10) con un 20 % de ciclos sin dato."""
    await arranca(dut)
    rng = random.Random(10)
    vs = [[rng.randint(modelo.MINIMO, modelo.MAXIMO) for _ in range(N)]
          for _ in range(3000)]
    await recorre(dut, vs, huecos=0.2, rng=rng)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos."""
    nombre = Path.cwd().parent.name               # 10a-…, 10b-…: una traza cada uno
    t = Traza(dut, ["rst", "ent_val", "ent", "sal_val", "sal"], nombre)
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    cap = cocotb.start_soon(t.captura(16))
    await arranca(dut, reloj=False)
    await RisingEdge(dut.clk)                     # un ciclo libre tras el reset
    await Timer(1, unit="ns")
    await recorre(dut, [[3, 1, 4, 1, 5, 9, 2, 6][:N], [8, 7, 6, 5, 4, 3, 2, 1][:N],
                        [2, 7, 1, 8, 2, 8, 1, 8][:N]])
    await cap
    t.guarda()
