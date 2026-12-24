from __future__ import annotations

import cocotb
from cocotb.triggers import RisingEdge
from cocotb.clock import Clock
from typing import List, Tuple

W, A = 16, 20
LIM = (1 << (A - 1)) - 1

class Entrada:
    def __init__(self, rst: bool, x_val: bool, resta: bool, x: int):
        self.rst = rst
        self.x_val = x_val
        self.resta = resta
        self.x = x

def integrador_modelo(entradas: List[Entrada], W=W, A=A) -> Tuple[List[int], List[int]]:
    lim = (1 << (A - 1)) - 1
    y, sat, sal = 0, 0, []
    for rst, val, resta, x in entradas:
        assert -(1 << (W - 1)) <= x < (1 << (W - 1))
        if rst:
            y, sat = 0, 0
        elif val:
            s = y - x if resta else y + x
            y, sat = min(max(s, -lim), lim), int(abs(s) > lim)
        sal.append((y, sat))
    return sal

@cocotb.test()
async def test_integrador(dut):
    clk = Clock(dut.clk, 10, units="ns")  # 100 MHz
    await clk.start()

    entradas = [
        Entrada(True, False, False, 0),
        Entrada(False, True, False, 1 << (W - 1)),
        Entrada(False, True, True, -(1 << (W - 1))),
        Entrada(False, False, False, 0),
    ]

    for i in range(10):
        await RisingEdge(dut.clk)
        entradas.append(Entrada(False, False, False, i))

    modelo = integrador_modelo(entradas)

    y_modelo, sat_modelo = [], []
    for y, sat in modelo:
        y_modelo.extend(y)
        sat_modelo.extend(sat)

    y_dut, sat_dut = [], []
    for i in range(len(entradas)):
        await RisingEdge(dut.clk)
        y_dut.append(int(dut.y))
        sat_dut.append(int(dut.sat))

    assert len(y_dut) == len(modelo)
    assert len(sat_dut) == len(modelo)

    for i, (y_m, s_m, y_d, s_d) in enumerate(zip(y_modelo, sat_modelo, y_dut, sat_dut)):
        if y_m != y_d or s_m != s_d:
            raise AssertionError(f"Fallo en ciclo {i}: esperado ({y_m}, {s_m}), obtenido ({y_d}, {s_d})")

    await RisingEdge(dut.clk)
