import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.binary import BinaryValue

@cocotb.test()
async def test_fifo_sincrona(dut):
    # Parámetros de la prueba
    AW = 4
    LIM = (1 << (AW - 1)) - 1
    
    # Generar el reloj
    clk_period = 10  # Periodo del reloj en ns
    cocotb.start_soon(Clock(dut.clk, clk_period, units="ns").start())

    # Aplicar reset sincronizado
    dut.rst <= 1
    await ClockCycles(dut.clk, 5)
    dut.rst <= 0

    # Casos límite
    cases = [
        (False, BinaryValue(0), False, "No debe escribir"),
        (True, BinaryValue(-32768), True, f"Debe saturar a {LIM}"),
        (True, BinaryValue(32767), True, f"Debe saturar a {-LIM-1}"),
        (False, BinaryValue(0), False, "No debe escribir")
    ]
    
    for case in cases:
        dut.x <= case[1]
        dut.x_val <= 1
        dut.resta <= case[3] == "Debe saturar a -2^15"
        
        await RisingEdge(dut.clk)
        
        assert int(dut.y) == int(case[3].split()[0]), f"Caso límite falló en el ciclo actual, valor esperado: {case[3].split()[0]}, obtenido: {dut.y}"
        assert dut.sat == (int(case[3].split()[1]) == "Debe saturar a -2^15"), f"Caso límite falló en el ciclo actual, valor esperado: {case.split()[1] == 'Debe saturar a -2^15'}, obtenido: {dut.sat}"
    
    # Casos aleatorios con semilla fija
    import numpy as np
    rng = np.random.default_rng(seed=42)
    es, ls = rng.random(100) < 0.3, rng.random(100) < 0.3
    
    for k in range(len(es)):
        dut.x <= BinaryValue(int(rng.integers(-32768, 32767)))
        dut.x_val <= 1
        dut.resta <= es[k]
        
        await RisingEdge(dut.clk)
        
        expected = simula([(es[k], dut.x.value.integer, ls[k]) for k in range(len(es))], AW=AW)[k]
        assert int(dut.y) == expected[0].integer if expected[0] is not None else 0, f"Caso aleatorio falló en el ciclo {k}, valor esperado: {expected[0]}, obtenido: {dut.y}"
        assert dut.sat.integer == (1 if expected[0] in [LIM, -LIM-1] else 0), f"Caso aleatorio falló en el ciclo {k}, valor esperado: {1 if expected[0] in [LIM, -LIM-1] else 0}, obtenido: {dut.sat}"
