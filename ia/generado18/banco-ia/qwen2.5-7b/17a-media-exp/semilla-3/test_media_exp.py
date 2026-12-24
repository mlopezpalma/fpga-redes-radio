import cocotb
from cocotb.triggers import RisingEdge, ClockCycles
from cocotb.result import TestFailure

W, K, G = 16, 4, 4
LATENCIA = 2

@cocotb.test()
async def test_media_exp(dut):
    # Configura el reloj y aplica reset
    clk = Clock(dut.clk, 10, units="ns")
    cocotb.start_soon(clk.start())
    dut.rst <= 1
    await ClockCycles(dut.clk, 2)
    dut.rst <= 0

    # Función para generar entradas y comparar salidas con el modelo
    def check_media_exp(x_val, x):
        expected = media_exp([(x_val, x)])
        actual = []
        for _ in range(len(expected)):
            await RisingEdge(dut.clk)
            if dut.y_val == 1:
                actual.append((dut.y.value.signed_integer, int(dut.y)))
        assert len(actual) == len(expected), "Número incorrecto de salidas"
        for (expected_y, expected_y_val), (actual_y, actual_y_val) in zip(expected, actual):
            assert expected_y_val == actual_y_val, f"Ciclo {len(actual)}, y_val incorrecta: {expected_y_val} != {actual_y_val}"
            assert expected_y == actual_y, f"Ciclo {len(actual)}, y incorrecto: {expected_y} != {actual_y}"

    # Casos límite
    check_media_exp(0, 0)
    check_media_exp(1, (1 << W) - 1)
    check_media_exp(1, -(1 << W))

    # Estímulos aleatorios con semilla fija para reproducibilidad
    import random
    random.seed(42)
    for _ in range(5):
        x = random.randint(-(1 << (W-1)), (1 << (W-1)) - 1)
        check_media_exp(1, x)

    raise TestFailure("El módulo no coincide con el modelo en todos los casos")
