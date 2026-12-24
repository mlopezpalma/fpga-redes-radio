#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import pytest
from cocotb import test, logic, clock
from media_exp import media_exp  # Importa el módulo a probar

@pytest.mark.parametrize("x_val, x", [
    (0, -1 << 15),  # Entrada cero con valor de señal negativo máximo
    (0, 1 << 15),   # Entrada cero con valor de señal positivo máximo
    (1, -1 << 10),  # Entrada x_val=1 con valor de señal negativo máximo
    (1, 1 << 10),   # Entrada x_val=1 con valor de señal positivo máximo
])
def test_media_exp_casos_limite(dut, x_val, x):
    """Testea el módulo media_exp con casos límite"""
    # Aplica reset y espera a que termine
    dut.rst <= 1
    await RisingEdge(dut.clk)
    dut.rst <= 0

    # Establece la entrada x_val=1 y envía señal de entrada x
    dut.x_val <= x_val
    dut.x <= x
    await RisingEdge(dut.clk)

    # Compara cada salida con el modelo, bit a bit y ciclo a ciclo según la latencia
    modelo = media_exp([(x_val, x)] * (2 + 1), W=16, K=4, G=4)
    for i, ((y_modelo, _), (y, _)) in enumerate(zip(modelo, dut.y)):
        if y != y_modelo:
            raise AssertionError(f"Ciclo {i+1}: Valor esperado {y_modelo} no coincide con valor obtenido {y}")

@pytest.mark.parametrize("x_val, x", [
    (0, -1 << 15),  # Entrada cero con valor de señal negativo máximo
    (0, 1 << 15),   # Entrada cero con valor de señal positivo máximo
    (1, -1 << 10),  # Entrada x_val=1 con valor de señal negativo máximo
    (1, 1 << 10),   # Entrada x_val=1 con valor de señal positivo máximo
])
def test_media_exp_aleatorio(dut, x_val, x):
    """Testea el módulo media_exp con estímulos aleatorios"""
    # Aplica reset y espera a que termine
    dut.rst <= 1
    await RisingEdge(dut.clk)
    dut.rst <= 0

    # Establece la entrada x_val=1 y envía señal de entrada x
    dut.x_val <= x_val
    dut.x <= x
    await RisingEdge(dut.clk)

    # Compara cada salida con el modelo, bit a bit y ciclo a ciclo según la latencia
    import random
    semilla = 42
    modelo = media_exp([(x_val, x)] * (2 + 1), W=16, K=4, G=4)
    for i in range(100):
        x_random = random.randint(-1 << 15, 1 << 15) if x_val else 0
        dut.x <= x_random
        await RisingEdge(dut.clk)
        modelo.append((x_val, x_random))
        assert dut.y[i] == modelo[-1][0], f"Ciclo {i+1}: Valor esperado no coincide con valor obtenido"

def test_media_exp_latencia(dut):
    """Testea el módulo media_exp con latencia"""
    # Aplica reset y espera a que termine
    dut.rst <= 1
    await RisingEdge(dut.clk)
    dut.rst <= 0

    # Establece la entrada x_val=1 y envía señal de entrada x
    dut.x_val <= 1
    dut.x <= -1 << 10
    await RisingEdge(dut.clk)

    # Compara cada salida con el modelo, bit a bit y ciclo a ciclo según la latencia
    modelo = media_exp([(1, -1 << 10)] * (2 + 1), W=16, K=4, G=4)
    for i, ((y_modelo, _), (y, _)) in enumerate(zip(modelo, dut.y)):
        if y != y_modelo:
            raise AssertionError(f"Ciclo {i+1}: Valor esperado {y_modelo} no coincide con valor obtenido {y}")
