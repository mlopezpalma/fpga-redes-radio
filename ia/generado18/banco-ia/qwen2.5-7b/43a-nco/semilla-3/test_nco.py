import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.binary import BinaryValue

LATENCIA = 4   # Ciclos desde que la fase entra en el acumulador hasta la salida


@cocotb.test()
async def test_nco(dut):
    cocotb.start_soon(Clock(dut.clk, 10).start())
    
    # Aplicar reset
    dut.rst <= 1
    await ClockCycles(dut.clk, 2)
    dut.rst <= 0

    # Generar estímulos dirigidos y aleatorios con semilla fija
    np.random.seed(42)

    for i in range(10):  # Prueba 10 ciclos
        x_val = BinaryValue(value=np.random.randint(-2**15, 2**15 - 1), n_bits=16)
        resta = BinaryValue(value=np.random.randint(0, 2), n_bits=1)

        dut.x_val <= x_val.integer
        dut.resta <= resta.integer
        await ClockCycles(dut.clk, LATENCIA + 1)  # Esperar la latencia

        y_modelo, _ = nco(i * 4, 1, N=32, P=16)
        y_modelo = BinaryValue(value=y_modelo[0], n_bits=20)

        assert dut.y == y_modelo.integer, f"Ciclo {i+1}: Valor esperado {y_modelo} vs obtenido {dut.y}"

    # Generar estímulos aleatorios
    for _ in range(5):
        x_val = BinaryValue(value=np.random.randint(-2**15, 2**15 - 1), n_bits=16)
        resta = BinaryValue(value=np.random.randint(0, 2), n_bits=1)

        dut.x_val <= x_val.integer
        dut.resta <= resta.integer
        await ClockCycles(dut.clk, LATENCIA + 1)  # Esperar la latencia

        y_modelo, _ = nco(np.random.randint(0, 256), 1, N=32, P=16)
        y_modelo = BinaryValue(value=y_modelo[0], n_bits=20)

        assert dut.y == y_modelo.integer, f"Ciclo {i+1}: Valor esperado {y_modelo} vs obtenido {dut.y}"

    # Verificar que el sat se active correctamente
    for x_val in [-2**15 + 1, -2**15, 2**15 - 1, 2**15]:
        dut.x_val <= x_val
        await ClockCycles(dut.clk, LATENCIA + 1)  # Esperar la latencia

        y_modelo, _ = nco(0, 1, N=32, P=16)
        y_modelo = BinaryValue(value=y_modelo[0], n_bits=20)

        assert dut.sat == (y_modelo.integer != dut.y), f"Valor esperado {y_modelo} vs obtenido {dut.y}"
