import cocotb
from collections import deque

@cocotb.test()
async def test_integrador(dut):
    """Banco de pruebas para el módulo integrador."""
    
    W, A = 16, 20
    LIM = (1 << (A - 1)) - 1
    
    # Generar reloj
    clk_period = 10  # en ns
    cocotb.start_soon(Clock(dut.clk, clk_period).start())
    
    # Aplicar reset
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    dut.rst.value = 0
    
    # Función para generar entradas y comparar salidas
    def check_output(expected, actual):
        for e, a in zip(expected, actual):
            if e != a:
                raise AssertionError(f"Ciclo {cycle}: Valor esperado {e} vs obtenido {a}")
    
    # Casos límite
    cases = [
        (0, 1, 0, 2**15),  # x_val=1, resta=0, x=limite superior
        (0, 1, 1, -2**15-1),  # x_val=1, resta=1, x=limite inferior + 1
        (0, 0, 0, 0),  # sin x_val
    ]
    
    expected = integrador([(rst, val, rest, x) for rst, val, rest, x in cases])
    actual = deque()
    
    dut.x.value = 2**W - 1  # x = maximo positivo
    dut.x_val.value = 0
    dut.resta.value = 0
    await RisingEdge(dut.clk)
    check_output(expected.pop(0), (dut.y.value.integer, dut.sat.value.integer))
    
    dut.x.value = -2**W + 1  # x = maximo negativo
    dut.x_val.value = 0
    dut.resta.value = 1
    await RisingEdge(dut.clk)
    check_output(expected.pop(0), (dut.y.value.integer, dut.sat.value.integer))
    
    dut.x_val.value = 1
    dut.resta.value = 0
    await RisingEdge(dut.clk)
    check_output(expected.pop(0), (dut.y.value.integer, dut.sat.value.integer))
    
    # Estímulos aleatorios con semilla fija
    import random
    random.seed(42)
    for _ in range(100):
        rst = 1 if random.random() < 0.1 else 0
        val = 1 if random.random() < 0.5 else 0
        rest = 0 if random.random() < 0.5 else 1
        x = (random.randint(-(2**(W-1)), 2**(W-1) - 1)) & ((1 << W) - 1)
        cases.append((rst, val, rest, x))
    
    expected = integrador([(rst, val, rest, x) for rst, val, rest, x in cases])
    actual.clear()
    for _ in range(len(cases)):
        await RisingEdge(dut.clk)
        actual.append((dut.y.value.integer, dut.sat.value.integer))
        check_output(expected.pop(0), (dut.y.value.integer, dut.sat.value.integer))
    
