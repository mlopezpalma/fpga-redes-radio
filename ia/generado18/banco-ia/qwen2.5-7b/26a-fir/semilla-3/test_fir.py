import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.result import TestFailure

@cocotb.test()
async def test_fir(dut):
    # Parámetros del módulo
    N = 41
    WX = 16
    WC = 18
    FRAC = 17
    WA = 34
    WO = 16
    SIMETRICO = 1
    COEF_FILE = "fir_coef.hex"
    
    # Generar el reloj y aplicar reset
    clk = dut.clk
    cocotb.start_soon(Clock(clk, 10).start())
    dut.rst <= 1
    await ClockCycles(clk, 5)
    dut.rst <= 0
    
    # Leer los coeficientes del archivo hex
    c = [int(line.strip(), 16) for line in open(COEF_FILE)]
    
    # Función para generar la entrada peor caso
    def peor_caso(c):
        hi, lo = (1 << (WX - 1)) - 1, -(1 << (WX - 1))
        return [lo if v < 0 else hi for v in reversed(c)]
    
    # Generar estímulos dirigidos y aleatorios
    import random
    
    # Caso límite: entrada constante
    x = [2**15] * N
    y_modelo = fir(x, c=c)
    dut.x <= x[0]
    dut.x_val <= 1
    for k in range(N):
        await RisingEdge(dut.clk)
        if k >= LATENCY:
            assert int(dut.y) == y_modelo[k], f"Error en ciclo {k}: Valor esperado {y_modelo[k]}, obtenido {int(dut.y)}"
    
    # Caso límite: entrada al máximo
    x = peor_caso(c)
    y_modelo = fir(x, c=c)
    dut.x <= x[0]
    dut.x_val <= 1
    for k in range(N):
        await RisingEdge(dut.clk)
        if k >= LATENCY:
            assert int(dut.y) == y_modelo[k], f"Error en ciclo {k}: Valor esperado {y_modelo[k]}, obtenido {int(dut.y)}"
    
    # Casos aleatorios
    random.seed(42)
    for _ in range(10):
        x = [random.randint(-(1 << (WX - 1)), (1 << (WX - 1)) - 1) for _ in range(N)]
        y_modelo = fir(x, c=c)
        dut.x <= x[0]
        dut.x_val <= 1
        for k in range(N):
            await RisingEdge(dut.clk)
            if k >= LATENCY:
                assert int(dut.y) == y_modelo[k], f"Error en ciclo {k}: Valor esperado {y_modelo[k]}, obtenido {int(dut.y)}"
    
    # Fallback: si no se ha encontrado ningún error, pasamos la prueba
    raise TestFailure("No se encontraron errores en los casos de prueba.")
