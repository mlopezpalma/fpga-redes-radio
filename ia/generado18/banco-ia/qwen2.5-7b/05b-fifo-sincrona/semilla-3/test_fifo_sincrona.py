import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.result import TestFailure

@cocotb.test()
async def test_fifo_sincrona(dut):
    AW = 20
    LIM = (1 << (AW - 1)) - 1
    model = simula

    # Generar el reloj
    clk_period = 10  # Periodo del reloj en ns
    clock = cocotb.start_soon(Clock(dut.clk, clk_period, units="ns").start())

    # Aplicar reset
    dut.rst.setimmediatevalue(0)
    await ClockCycles(dut.clk, 5)
    dut.rst.value = 1
    await ClockCycles(dut.clk, 5)
    dut.rst.value = 0

    # Casos límite
    await RisingEdge(dut.clk)
    dut.x.value = -LIM
    dut.x_val.value = 1
    dut.resta.value = 0
    await ClockCycles(dut.clk, 2)
    assert dut.y.value == LIM and dut.sat.value == 0, f"Error en ciclo {cocotb.utils.get_sim_time('ns') // clk_period}: y={dut.y.value}, esperado={LIM}"
    
    await RisingEdge(dut.clk)
    dut.x.value = -LIM
    dut.x_val.value = 1
    dut.resta.value = 1
    await ClockCycles(dut.clk, 2)
    assert dut.y.value == -LIM and dut.sat.value == 0, f"Error en ciclo {cocotb.utils.get_sim_time('ns') // clk_period}: y={dut.y.value}, esperado=-{LIM}"

    # Casos aleatorios
    test_cases = [
        (1, LIM, 1),
        (1, -LIM, 0),
        (0, None, 0),
        (1, -2**15 + 1, 1),
        (1, -2**15 - 1, 1),
    ]

    for i in range(10):  # Generar 10 casos aleatorios
        x_val = 1 if i % 2 == 0 else 0
        resta = i % 3 != 0
        x = LIM if (i // 3) % 2 == 0 else -LIM + (-1)**(i // 3)
        dut.x.value = x
        dut.x_val.value = x_val
        dut.resta.value = resta
        await RisingEdge(dut.clk)
        expected_y, expected_sat = model([(x_val, x, resta)], AW=AW)[0]
        assert dut.y.value == expected_y and dut.sat.value == expected_sat, f"Error en ciclo {cocotb.utils.get_sim_time('ns') // clk_period}: y={dut.y.value}, esperado={expected_y}, sat={dut.sat.value}, esperado={expected_sat}"

    await RisingEdge(dut.clk)
    dut._log.info("Test finalizado correctamente")
