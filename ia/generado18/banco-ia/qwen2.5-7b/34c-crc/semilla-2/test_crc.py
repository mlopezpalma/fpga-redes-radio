import cocotb
from cocotb.triggers import ClockCycles, RisingEdge
from cocotb.result import TestFailure

@cocotb.test()
async def test_crc_paralelo(dut):
    # Parámetros del CRC
    W = 32
    D = 8
    POLY = int("04C11DB7", 16)
    INIT = -1
    XOROUT = -1
    REFLEJADO = 1

    # Establecer parámetros en el DUT
    dut.W.value = W
    dut.POLY.value = POLY
    dut.INIT.value = INIT
    dut.XOROUT.value = XOROUT
    dut.REFLEJADO.value = REFLEJADO

    # Configurar reloj y sincronizar
    clk = Clock(dut.clk, 10, units="ns")
    cocotb.start_soon(clk.start())

    # Aplicar reset
    dut.rst.value = 1
    await ClockCycles(dut.clk, 5)
    dut.rst.value = 0

    # Casos límite
    test_cases = [
        ([], []),
        ([0xFF] * D, [0]),
        ([0x12, 0x34, 0x56] + [0] * (D - 8), [0xCBF43926 >> (i * 8) & 0xFF for i in range(W // 8)]),
    ]

    # Simular con semilla fija
    import random
    random.seed(42)
    for _ in range(100):
        data = [random.randint(0, 255) for _ in range(D)]
        expected_crc = crc_mensaje(data, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO)

        # Enviar datos
        dut.d.value = data[0]
        await RisingEdge(dut.clk)
        for d in data[1:]:
            dut.d.value = d
            await ClockCycles(dut.clk, D - 1)
            expected_crc = (expected_crc >> 8) ^ paso_matriz(expected_crc & ((1 << 8) - 1), d, *matrices(D=D, W=W, POLY=POLY, REFLEJADO=REFLEJADO))

        # Leer CRC y comparar
        actual_crc = [dut.crc.value.integer >> (i * 8) & 0xFF for i in range(W // 8)]
        if expected_crc != actual_crc:
            raise TestFailure(f"Error en ciclo {len(test_cases) + _}:\nExpected: {expected_crc}\nGot:     {actual_crc}")

    # Comparar residuo con el modelo
    residual = [dut.residuo.value.integer >> (i * 8) & 0xFF for i in range(W // 8)]
    expected_residual = residuo(W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO)
    if residual != [expected_residual >> (i * 8) & 0xFF for i in range(W // 8)]:
        raise TestFailure(f"Residuo incorrecto:\nExpected: {expected_residual}\nGot:     {residual}")

    print("Pruebas completas exitosamente.")
