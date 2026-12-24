"""Banco del ejercicio 47.9: C bit a bit y ciclos de un array R × C."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

W, ACC = 8, 24


async def reinicia(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ent_val.value = dut.ent_pri.value = dut.ent_ult.value = 0
    dut.a_col.value = dut.b_fila.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, productos, huecos=0, sobran=40):
    R, C = len(dut.a_col) // W, len(dut.b_fila) // W
    ciclos, inicios = [], []
    for A, B in productos:
        K = A.shape[1]
        inicios.append(len(ciclos))
        ciclos += [(1, int(k == 0), int(k == K - 1), A[:, k], B[k, :]) for k in range(K)]
        ciclos += [(0, 0, 0, None, None)] * huecos
    sal = []
    await RisingEdge(dut.clk)
    for t in range(len(ciclos) + sobran):
        await FallingEdge(dut.clk)
        val, pri, ult, a, b = ciclos[t] if t < len(ciclos) else (0, 0, 0, None, None)
        dut.ent_val.value, dut.ent_pri.value, dut.ent_ult.value = val, pri, ult
        if a is not None:
            dut.a_col.value = modelo.empaqueta(a, W)
            dut.b_fila.value = modelo.empaqueta(b, W)
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.sal_val.value):
            c = modelo.desempaqueta(dut.c.value.to_unsigned(), R * C, ACC)
            sal.append((t + 1, [c[C * i:C * i + C] for i in range(R)]))
    await RisingEdge(dut.clk)
    for (A, B), (_, Cm) in zip(productos, sal):
        assert Cm == modelo.producto(A, B).tolist()
    assert len(sal) == len(productos)
    return R, C, inicios, sal


def aleatorias(rng, R, C, K):
    A = np.array([[rng.randint(-128, 127) for _ in range(K)] for _ in range(R)])
    B = np.array([[rng.randint(-128, 127) for _ in range(C)] for _ in range(K)])
    return A, B


@cocotb.test()
async def aislados(dut):
    """Latencia de productos aislados frente a K + (R − 1) + (C − 1) + 2."""
    await reinicia(dut)
    rng = random.Random(9)
    R, C = len(dut.a_col) // W, len(dut.b_fila) // W
    for K in (1, 3, 7, 20):
        _, _, ini, sal = await ejecuta(dut, [aleatorias(rng, R, C, K)])
        assert sal[0][0] - ini[0] == modelo.latencia(R, C, K)


@cocotb.test()
async def aleatoria(dut):
    """20 productos seguidos con K ≥ R + C − 1 al azar (semilla 9)."""
    await reinicia(dut)
    rng = random.Random(9)
    R, C = len(dut.a_col) // W, len(dut.b_fila) // W
    Ks = [rng.randint(R + C - 1, 3 * (R + C)) for _ in range(20)]
    _, _, ini, sal = await ejecuta(dut, [aleatorias(rng, R, C, K) for K in Ks])
    for q, (t, _) in enumerate(sal):
        assert t - ini[q] == modelo.latencia(R, C, Ks[q])
    assert sal[-1][0] - ini[0] == modelo.ciclos_flujo(R, C, Ks)
