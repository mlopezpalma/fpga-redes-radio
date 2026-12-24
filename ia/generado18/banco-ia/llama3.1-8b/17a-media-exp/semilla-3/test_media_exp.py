import cocotb
from cocotb.triggers import RisingEdge, FallingEdge
from cocotb.clock import Clock
import random
import model  # El modelo de referencia en Python

# Parámetros del módulo
W = 16
K = 4
G = 4
LATENCIA = 2

@cocotb.test()
async def test_media_exp(dut):
    # Genera el reloj del puerto clk a 100 MHz
    clock = Clock(dut.clk, 10, units="ns")
    cocotb.start_soon(clock.start())

    # Aplica reset
    dut.rst <= 1
    await RisingEdge(dut.clk)
    dut.rst <= 0

    # Estimulos dirigidos (casos límite)
    for x in [0, -1 << W, 1 << W]:
        dut.x_val.value = 1
        dut.x.value = x
        await RisingEdge(dut.clk)

    # Estimulos aleatorios con semilla fija
    random.seed(42)
    entradas = []
    for _ in range(100):
        val = random.randint(0, 1)
        x = random.randint(-(1 << W), (1 << W) - 1)
        entradas.append((val, x))

    # Simula el proceso de media exponencial
    sal_modelo = model.media_exp([(v, x) for v, x in entradas])
    sal_obtenidas = []
    acc, y_val = 0, 0
    for i, (val, x) in enumerate(entradas):
        # Actualiza el valor de salida registrada
        if val:
            acc = acc + (((x << G) - acc) >> K)
            assert -(1 << (W - 1)) << G <= acc <= ((1 << (W - 1)) - 1) << G, "acc sale de [MIN·2^G, MAX·2^G]"
        y = (acc + (1 << (G - 1))) >> G
        sal_obtenidas.append((y, val))
        if i >= LATENCIA:
            assert sal_modelo[i-LATENCIA][0] == y and sal_modelo[i-LATENCIA][1] == val, f"Ciclo {i}: Salida no coincide con el modelo. Esperado: {sal_modelo[i-LATENCIA]}, obtenido: {(y, val)}"
        # Actualiza las entradas para la siguiente iteración
        dut.x_val.value = val
        dut.x.value = x
        await RisingEdge(dut.clk)

    # Compara cada salida con el modelo
    for i in range(len(sal_modelo)):
        assert sal_modelo[i][0] == sal_obtenidas[i][0] and sal_modelo[i][1] == sal_obtenidas[i][1], f"Ciclo {i}: Salida no coincide con el modelo. Esperado: {sal_modelo[i]}, obtenido: {(sal_obtenidas[i])}"

    # Compara cada salida con el modelo, bit a bit
    for i in range(len(sal_modelo)):
        assert bin(sal_modelo[i][0]) == bin(sal_obtenidas[i][0]) and sal_modelo[i][1] == sal_obtenidas[i][1], f"Ciclo {i}: Salida no coincide con el modelo. Esperado: {sal_modelo[i]}, obtenido: {(sal_obtenidas[i])}"
