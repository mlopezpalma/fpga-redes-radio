import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer
from cocotb.regression import TestFactory
import random

W, A = 16, 20
LIM = (1 << (A - 1)) - 1
LATENCIA = 1

@cocotb.test()
async def test_integrador(dut):
    # Configurar el reloj
    clock = Clock(dut.clk, 10, units="ns")  # 10 ns period
    cocotb.start_soon(clock.start())

    # Aplicar reset
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Generar datos de entrada
    random.seed(42)  # Semilla fija para reproducibilidad
    data_in = []
    for i in range(100):  # Número de ciclos de prueba
        x_val = random.choice([0, 1])
        resta = random.choice([0, 1])
        x = random.randint(-(1 << (W - 1)), (1 << (W - 1)) - 1)
        data_in.append((x_val, resta, x))

    # Simular el modelo
    expected_out = integrador(data_in)

    # Iniciar las salidas esperadas en la simulación
    dut.y.value = int(expected_out[0][0])
    dut.sat.value = expected_out[0][1]

    for i in range(1, len(expected_out)):
        await RisingEdge(dut.clk)
        expected_y, expected_sat = expected_out[i]
        
        # Comparar los valores esperados con los obtenidos
        assert int(dut.y) == expected_y, f"En ciclo {i}, y esperado: {expected_y}, obtenido: {int(dut.y)}"
        assert dut.sat.value.integer == expected_sat, f"En ciclo {i}, sat esperado: {expected_sat}, obtenido: {dut.sat.value.integer}"
