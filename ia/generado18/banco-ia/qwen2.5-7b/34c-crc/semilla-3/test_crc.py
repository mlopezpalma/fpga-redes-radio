import cocotb
from cocotb.triggers import RisingEdge, ClockCycles
from cocotb.result import TestFailure

@cocotb.test()
async def test_crc_paralelo(dut):
    # Parámetros del CRC32
    W = 32
    POLY = 0x04C11DB7
    INIT = 0xFFFFFFFF
    XOROUT = 0xFFFFFFFF
    REFLEJADO = 1

    # Generar reloj
    clk = cocotb.start_soon(Clock(dut.clk, 10).start())

    # Aplicar reset
    dut.rst <= 1
    await ClockCycles(dut.clk, 5)
    dut.rst <= 0

    # Estímulo dirigido: casos límite
    await cocotb.start(test_crc(dut, [0x00] * (W // 8), W, POLY, INIT, XOROUT, REFLEJADO))
    await cocotb.start(test_crc(dut, [0xFF] * (W // 8), W, POLY, INIT, XOROUT, REFLEJADO))

    # Estímulo aleatorio con semilla fija
    import random
    random.seed(42)
    for _ in range(10):
        msg = [random.getrandbits(W) for _ in range(random.randint(1, 10))]
        await cocotb.start(test_crc(dut, msg, W, POLY, INIT, XOROUT, REFLEJADO))

async def test_crc(dut, datos, W, POLY, INIT, XOROUT, REFLEJADO):
    # Convertir datos a bits
    bits = [bit for d in datos for bit in reversed(bin(d)[2:].zfill(W))]

    # Comparar con modelo crc_serie
    expected = cocotb.start_soon(crc_serie(bits, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO))

    # Empezar a suministrar datos al DUT
    dut.d <= 0x00
    await ClockCycles(dut.clk, len(bits))
    for i in range(len(bits)):
        dut.d <= int(bits[i])
        await RisingEdge(dut.clk)
        if (await expected.join()) != (int((await cocotb.start(crc_mensaje([dut.o.value.integer], D=W, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO)).join()))):
            raise TestFailure(f"Ciclo {i}: Valor esperado {expected.result:08X}, obtenido {(await cocotb.start(crc_mensaje([dut.o.value.integer], D=W, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO)).join()):08X}")

    # Comparar con modelo crc_mensaje
    expected = cocotb.start_soon(crc_mensaje(bits, D=W, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO))
    await ClockCycles(dut.clk, len(bits) + 1)
    if (await expected.join()) != (int((await cocotb.start(crc_mensaje([dut.o.value.integer], D=W, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO)).join()))):
        raise TestFailure(f"Ciclo {len(bits)}: Valor esperado {expected.result:08X}, obtenido {(await cocotb.start(crc_mensaje([dut.o.value.integer], D=W, W=W, POLY=POLY, INIT=INIT, XOROUT=XOROUT, REFLEJADO=REFLEJADO)).join()):08X}")
