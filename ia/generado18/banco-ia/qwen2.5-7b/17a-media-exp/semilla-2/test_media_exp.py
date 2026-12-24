import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer
from cocotb.regression import TestFactory
import random

W, K, G = 16, 4, 4
LATENCIA = 2

@cocotb.test()
async def test_media_exp(dut):
    # Generar el reloj del puerto clk
    clock = Clock(dut.clk, 10, units="ns")  # 100 MHz
    cocotb.start_soon(clock.start())

    # Aplicar reset
    dut.rst <= 1
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst <= 0

    # Función para verificar la salida bit a bit y ciclo a ciclo
    def check_output(ciclo, expected_y, expected_y_val):
        actual_y = int(dut.y.value.binstr)
        actual_y_val = (dut.y_val == 1)
        assert actual_y == expected_y and actual_y_val == expected_y_val, f"Ciclo {ciclo}: Valor esperado: y={expected_y}, y_val={expected_y_val}; Valor obtenido: y={actual_y}, y_val={actual_y_val}"

    # Casos límite
    dut.x <= -1 << (W-1)
    await RisingEdge(dut.clk)
    check_output(1, -1 << (W-1), 0)

    dut.x <= (1 << (W-1)) - 1
    await RisingEdge(dut.clk)
    check_output(2, (1 << (W-1)) - 1, 0)

    # Casos aleatorios con semilla fija para reproducibilidad
    random.seed(42)
    entradas = [(random.randint(0, 1), random.randint(-(1 << (W-1)), (1 << (W-1)) - 1)) for _ in range(50)]
    
    # Simular las entradas y verificar la salida
    for ciclo, (x_val, x) in enumerate(entradas):
        dut.x <= x
        dut.x_val <= x_val
        await RisingEdge(dut.clk)
        
        if ciclo >= LATENCIA:
            expected_y = media_exp([(1, x)] * (ciclo - LATENCIA + 1), W=W, K=K, G=G)[ciclo - LATENCIA][0]
            expected_y_val = entradas[ciclo - LATENCIA][0]
            check_output(ciclo + 1, expected_y, expected_y_val)

    # Verificar la latencia
    for ciclo in range(50, 50 + LATENCIA):
        x_val, x = entradas[ciclo - LATENCIA]
        dut.x <= x
        dut.x_val <= x_val
        await RisingEdge(dut.clk)
        
        if ciclo >= LATENCIA:
            expected_y = media_exp([(1, x)] * (ciclo - LATENCIA + 1), W=W, K=K, G=G)[ciclo - LATENCIA][0]
            check_output(ciclo + 1, expected_y, entradas[ciclo - LATENCIA - 1][0])

    # Verificar la respuesta al escalón
    for n in range(5):
        y = int(dut.y.value.binstr)
        assert y == media_exp([(1, (1 << 10))] * (n + LATENCIA), W=W, K=K, G=G)[n][0], f"Respuesta al escalón en ciclo {n}: Valor esperado: {media_exp([(1, (1 << 10))] * (n + LATENCIA), W=W, K=K, G=G)[n][0]}, Valor obtenido: {y}"

cocotb.regression.TestFactory(test_media_exp).start()
