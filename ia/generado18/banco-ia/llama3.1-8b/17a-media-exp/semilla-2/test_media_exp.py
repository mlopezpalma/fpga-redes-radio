import cocotb
from cocotb.triggers import RisingEdge, FallingEdge
from cocotb.binary import BinaryValue
import random
import numpy as np

W, K, G = 16, 4, 4
LATENCIA = 2

@cocotb.test()
def test_media_exp(dut):
    clk = dut.clk
    rst = dut.rst
    x_val = dut.x_val
    x = BinaryValue(width=W, resolve_by_value=True)
    y = BinaryValue(width=W+G, resolve_by_value=True)
    y_val = BinaryValue(width=1, resolve_by_value=True)

    # Aplicar reset
    rst <= 1
    for _ in range(5):
        cocotb.start_soon(clk.periodic(10))
        await RisingEdge(clk)

    rst <= 0

    # Casos límite: escalón positivo y negativo
    entradas = [(1, 2**15)] * (W + LATENCIA)
    sal_modelo = media_exp(entradas, W=W, K=K, G=G)
    for i, (y_esperado, _) in enumerate(sal_modelo):
        x <= BinaryValue(int(y_esperado), width=W+G)
        await RisingEdge(clk)
        assert y.value == int(y_esperado), f"Error en ciclo {i}: esperaba {y_esperado}, obtuve {y.value}"

    # Estímulo aleatorio
    random.seed(42)  # Semilla fija para reproducibilidad
    entradas = []
    for _ in range(100):
        val = random.randint(0, 1)
        x <= BinaryValue(random.randint(-2**15 + 1, 2**15 - 1), width=W)
        entradas.append((val, x.value))
    sal_modelo = media_exp(entradas, W=W, K=K, G=G)
    for i, (y_esperado, y_val_esperado) in enumerate(sal_modelo):
        if i < LATENCIA:
            continue
        x <= BinaryValue(int(y_esperado), width=W+G)
        await RisingEdge(clk)
        assert y.value == int(y_esperado), f"Error en ciclo {i}: esperaba {y_esperado}, obtuve {y.value}"
        if i >= LATENCIA:
            assert y_val.value == y_val_esperado, f"Error en ciclo {i}: esperaba {y_val_esperado}, obtuvo {y_val.value}"

    # Verificar que no haya cambios posteriores
    for _ in range(10):
        await RisingEdge(clk)
        assert y.value == 0, "Salida no cero después del final"
