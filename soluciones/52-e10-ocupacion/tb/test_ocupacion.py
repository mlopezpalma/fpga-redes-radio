"""Banco del ejercicio 47.10: C bit a bit, y los contadores total y utiles frente a la fórmula."""
import random

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

W, ACC = 8, 24


@cocotb.test()
async def flujo(dut):
    """24 productos seguidos (semilla 10): utiles = ΣK y total = ΣK + 2(N − 1) + R."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ent_val.value = dut.ent_pri.value = dut.ent_ult.value = 0
    dut.a_col.value = dut.b_fila.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    N = len(dut.a_col) // W
    rng = random.Random(10)
    Ks = [rng.randint(2 * N - 1, 4 * N) for _ in range(24)]
    prod = []
    for K in Ks:
        A = np.array([[rng.randint(-128, 127) for _ in range(K)] for _ in range(N)])
        B = np.array([[rng.randint(-128, 127) for _ in range(N)] for _ in range(K)])
        prod.append((A, B))
    ciclos = [(1, int(k == 0), int(k == A.shape[1] - 1), A[:, k], B[k, :])
              for A, B in prod for k in range(A.shape[1])]
    sal = []
    await RisingEdge(dut.clk)
    for t in range(len(ciclos) + 30):
        await FallingEdge(dut.clk)
        val, pri, ult, a, b = ciclos[t] if t < len(ciclos) else (0, 0, 0, None, None)
        dut.ent_val.value, dut.ent_pri.value, dut.ent_ult.value = val, pri, ult
        if a is not None:
            dut.a_col.value = modelo.empaqueta(a, W)
            dut.b_fila.value = modelo.empaqueta(b, W)
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.sal_val.value):
            c = modelo.desempaqueta(dut.c.value.to_unsigned(), N * N, ACC)
            sal.append((t + 1, [c[N * i:N * i + N] for i in range(N)],
                        int(dut.total.value), int(dut.utiles.value)))
    assert len(sal) == len(prod)
    for (A, B), (_, C, _, _) in zip(prod, sal):
        assert C == modelo.producto(A, B).tolist()
    _, _, total, utiles = sal[-1]
    assert utiles == sum(Ks), f"utiles = {utiles}, ΣK = {sum(Ks)}"
    assert total == modelo.ciclos_flujo(N, Ks), f"total = {total} ≠ {modelo.ciclos_flujo(N, Ks)}"
    dut._log.info(f"ocupación medida por el hardware: {utiles}/{total} = {utiles / total:.4f}")
