import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer


@cocotb.test()
async def test_fifo_sincrona(dut):
    # Configurar reloj
    clock = Clock(dut.clk, 10, units="ns")  # 100 MHz
    cocotb.start_soon(clock.start())

    # Aplicar reset
    dut.rst <= 1
    for _ in range(5):
        await RisingEdge(dut.clk)
    dut.rst <= 0

    # Casos límite
    await test_case(dut, [(0, 0, 0), (1, -128, 0), (1, 127, 0), (1, 128, 1), (1, -129, 1)])

    # Casos aleatorios con semilla fija
    import numpy as np
    rng = np.random.default_rng(5)
    for i in range(100):
        esc = bool(rng.random() < 0.5)
        din = rng.integers(-128, 128) if esc else -1
        lee = bool(rng.random() < 0.5)
        await test_case(dut, [(esc, din, lee)])


async def test_case(dut, inputs):
    model = cocotb=top.model.FifoSincrona(AW=4)
    for i in range(len(inputs)):
        esc, din, lee = inputs[i]
        dut.x <= din if esc else -128
        dut.x_val <= 1 if esc else 0
        dut.resta <= 1 if lee else 0
        await RisingEdge(dut.clk)
        model_input = (esc, din, lee)
        expected_output = model.flanco(*model_input)
        actual_output = (
            int(dut.y == expected_output[0]),
            int(dut.sat == expected_output[1])
        )
        assert actual_output == expected_output, f"Cycle {i}: Expected {expected_output}, got {actual_output}"
