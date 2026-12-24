import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles

@cocotb.test()
async def test_crc_paralelo(dut):
    # Configuración del reloj y reset
    clk = Clock(dut.clk, 10, units="ns")  # 100 MHz
    cocotb.start_soon(clk.start())

    # Aplicar reset
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    
    # Liberar el reset
    dut.rst_n.value = 1

    # Parámetros del CRC32
    W = 32
    POLY = 0x04C11DB7
    INIT = 0xFFFFFFFF
    XOROUT = 0xFFFFFFFF
    REFLEJADO = 1

    # Semilla fija para la generación de estímulos aleatorios
    import random
    random.seed(42)

    async def send_data(data, D):
        for i in range(D):
            await RisingEdge(dut.clk)
            dut.data.value = (data >> i) & 1

    # Pruebas con casos límite
    cases = [
        ([0x00] * W, 0),
        ([INIT] + [0x00] * (W - 1), INIT ^ XOROUT),
        ([POLY] + [0x00] * (W - 1), 0)
    ]

    for data, expected in cases:
        dut.expected_crc.value = expected
        await send_data(data, W)
        assert int(dut.crc_out) == expected, f"Falló en ciclo {dut.clk.count}, esperado: {expected:08X}, obtenido: {int(dut.crc_out):08X}"

    # Pruebas con estímulos aleatorios
    for _ in range(10):
        data = [random.randint(0, 255) for _ in range(W)]
        expected_crc = cocotb.start_soon(crc_mensaje(data, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO))
        await send_data(data, W)
        assert int(dut.crc_out) == expected_crc.result(), f"Falló en ciclo {dut.clk.count}, esperado: {expected_crc.result():08X}, obtenido: {int(dut.crc_out):08X}"

    print("Pruebas completadas exitosamente.")
