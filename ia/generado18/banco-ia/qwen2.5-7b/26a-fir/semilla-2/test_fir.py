import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.result import TestFailure

@cocotb.test()
async def test_fir(dut):
    # Parámetros de la prueba
    N = 41
    WX = 16
    WC = 18
    FRAC = 17
    WA = 34
    WO = 16
    LATENCIA = 4
    
    # Generar el reloj
    clk_period = 10  # periodo del reloj en ns
    cocotb.start_soon(Clock(dut.clk, clk_period, units="ns").start())

    # Aplicar reset
    dut.rst <= 1
    await ClockCycles(dut.clk, 2)
    dut.rst <= 0

    # Función para generar la secuencia de entrada
    def genera_entrada():
        import random
        random.seed(42)  # Semilla fija
        return [random.randint(-1 << (WX - 1), 1 << (WX - 1) - 1) for _ in range(N)]

    # Secuencia de entrada para casos límite
    x_limites = [-1 << (WX - 1), 0, 1 << (WX - 1) - 1]
    y_limites = [fir([x] * N) for x in x_limites]

    # Secuencia de entrada aleatoria
    x_aleatorio = genera_entrada()
    y_aleatorio = fir(x_aleatorio)

    # Simulación de la secuencia límite
    for i, (x_val, y_val) in enumerate(zip(x_limites * N, y_limites * N)):
        dut.x <= x_val
        dut.x_val <= 1
        await ClockCycles(dut.clk, LATENCIA)
        assert int(dut.y) == y_val[i], f"Ciclo {i}: Valor esperado {y_val[i]:0{WO}b}, obtenido {int(dut.y):0{WO}b}"

    # Simulación de la secuencia aleatoria
    for i, (x_val, y_val) in enumerate(zip(x_aleatorio * N, y_aleatorio * N)):
        dut.x <= x_val
        dut.x_val <= 1
        await ClockCycles(dut.clk, LATENCIA)
        assert int(dut.y) == y_val[i], f"Ciclo {i}: Valor esperado {y_val[i]:0{WO}b}, obtenido {int(dut.y):0{WO}b}"

    raise TestFailure("La prueba no ha encontrado errores")
