import cocotb
from cocotb.triggers import RisingEdge, ClockCycles
from cocotb.result import TestFailure

@cocotb.test()
async def test_integrador(dut):
    W, A = 16, 20
    LIM = (1 << (A - 1)) - 1
    LATENCIA = 1

    # Configurar el reloj y aplicar reset
    clk = dut.clk
    cocotb.start_soon(Clock(clk, 10).start())
    dut.rst <= 1
    await ClockCycles(clk, 2)
    dut.rst <= 0

    # Función para generar entradas y comparar salidas con el modelo
    async def run_test(entradas):
        model = integrador([(rst.val, x_val.val, resta.val, x.val) for rst, x_val, resta, x in entradas])
        cocotb.log.info(f"Modelo: {model}")
        dut_i = 0
        for i, (rst, x_val, resta, x) in enumerate(entradas):
            await RisingEdge(clk)
            if i >= LATENCIA:
                y_sim = int(dut.y.value.binstr)
                sat_sim = int(dut.sat.value)
                y_exp, sat_exp = model[dut_i]
                dut_i += 1
                if y_sim != y_exp or sat_sim != sat_exp:
                    raise TestFailure(f"Error en ciclo {i - LATENCIA + 1}: "
                                      f"y_exp: {y_exp}, y_sim: {y_sim} (sat: {sat_exp}, sat_sim: {sat_sim})")

    # Casos límite
    casos_limite = [
        (0, 0, 0, -32768), (1, 0, 0, -32768),  # x_val no activado
        (0, 1, 0, 32768), (1, 1, 0, 32768),    # x_val activado, resta = 0
        (0, 1, 1, -32768), (1, 1, 1, -32768)   # x_val activado, resta = 1
    ]
    await run_test(casos_limite)

    # Casos aleatorios con semilla fija
    import random
    random.seed(42)
    casos_aleatorios = [
        (0, 0, 0, x) for x in [random.randint(-32768, 32767) for _ in range(10)]
    ] + [
        (1, 1, r, x) for r in [0, 1] for x in [-32768, 32767]
    ]
    await run_test(casos_aleatorios)
