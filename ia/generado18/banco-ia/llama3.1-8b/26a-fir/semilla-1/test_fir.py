#!/usr/bin/env python
# -*- coding: utf-8 -*-

import os
from pathlib import Path
import cocotb
from cocotb.lib.reduce_ops import reduce_sum
from random import randint
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge

N = 41          # tomas
WX = 16         # bits de la entrada
WC = 18         # bits de los coeficientes
FRAC = 17       # bits fraccionarios de los coeficientes (Q1.17)
WA = 34         # bits de las sumas parciales (wa_minimo de los coeficientes)
WO = 16         # bits de la salida
LATENCIA = 4    # flancos desde que se acepta x hasta que sale y

@cocotb.test()
async def test_fir(dut):
    # Generar el reloj del puerto clk
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())

    # Aplicar el reset
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Manda estímulos dirigidos (casos límite) y aleatorios con semilla fija
    xs_dirigido = [0] * N + [-1, 1]
    xs_aleatorio = [randint(-2**WX, 2**WX - 1) for _ in range(100)]
    xs = xs_dirigido + xs_aleatorio

    # Comparar cada salida con el modelo
    c = lee_hex()
    ys_modelo = fir(xs, c=c)
    ys_obtenidas = []
    for i, x in enumerate(xs):
        dut.x.value = x
        dut.x_val.value = 1 if i >= len(xs_dirigido) else 0
        await RisingEdge(dut.clk)
        ys_obtenidas.append(int(dut.y.value))
        assert ys_modelo[i] == ys_obtenidas[-1], f"Error en ciclo {i}: valor esperado {ys_modelo[i]}, obtenido {ys_obtenidas[-1]}"

    # Verificar que la salida no se haya saturado
    for i in range(len(ys_obtenidas)):
        assert 0 <= ys_obtenidas[i] < 2**WO, f"Error en ciclo {i}: valor {ys_obtenidas[i]} fuera de rango [0, 2^WO)"

if __name__ == "__main__":
    os.system("rm fir_coef.hex")
    c = disena()
    escribe_hex(c)
