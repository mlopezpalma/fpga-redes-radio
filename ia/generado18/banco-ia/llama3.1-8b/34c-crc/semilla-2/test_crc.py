import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer
from cocotb.binary import BinaryValue
import random
import numpy as np

def crc_mensaje(datos, D=8, **p):
    """CRC de una lista de palabras de D bits, como el diseño: estado INIT, D bits por ciclo, XOROUT."""
    s = p["INIT"]
    for d in datos:
        s = paso(s, d, D, **p)
    return s ^ p["XOROUT"]

@cocotb.test()
def test_crc(dut):
    # Genera reloj
    clk = Clock(dut.clk, 10, units="ns")  # Periodo 10 ns
    cocotb.start_soon(clk.start())

    # Reset
    dut.rst <= 1
    await RisingEdge(dut.clk)
    dut.rst <= 0

    # Casos límite (residuo ok y no-ok)
    crc32 = CRC32["INIT"]
    crc16_ccitt = CRC16_CCITT["INIT"]
    crc8 = CRC8["INIT"]

    for _ in range(10):  # Para cada caso, varias veces
        d = np.random.randint(0, 2**8, size=4)
        crc32_ = crc_mensaje(d, **CRC32)
        crc16_ccitt_ = crc_mensaje(d, **CRC16_CCITT)
        crc8_ = crc_mensaje(d, **CRC8)

        # Simula el módulo
        dut.DIN <= 0
        await RisingEdge(dut.clk)
        for i in range(4):
            dut.DIN <= d[i]
            await RisingEdge(dut.clk)
        assert dut.CRC_OUT.value == crc32_

        # Compara con modelo bit a bit y ciclo a ciclo según la latencia de la especificación
        crc32_modelo = crc_mensaje(d, **CRC32)
        for i in range(4):
            if crc32_modelo >> (8 * i) & 0xFF != dut.CRC_OUT.value:
                raise AssertionError(f"Ciclo {i} CRC-32: esperado {crc32_modelo >> (8 * i) & 0xFF:X}, obtenido {dut.CRC_OUT.value:X}")

        crc16_ccitt_modelo = crc_mensaje(d, **CRC16_CCITT)
        for i in range(2):
            if crc16_ccitt_modelo >> (8 * i) & 0xFF != dut.CRC_OUT.value:
                raise AssertionError(f"Ciclo {i} CRC-16/CCITT: esperado {crc16_ccitt_modelo >> (8 * i) & 0xFF:X}, obtenido {dut.CRC_OUT.value:X}")

        crc8_modelo = crc_mensaje(d, **CRC8)
        for i in range(1):
            if crc8_modelo >> (8 * i) & 0xFF != dut.CRC_OUT.value:
                raise AssertionError(f"Ciclo {i} CRC-8: esperado {crc8_modelo >> (8 * i) & 0xFF:X}, obtenido {dut.CRC_OUT.value:X}")

        # Prueba de residuo ok y no-ok
        crc32_residuo = crc_mensaje([0x12, 0x34, 0x56], **CRC32)
        assert dut.CRC_OUT.value == crc32_residuo

    # Casos límite (residuo ok y no-ok) con datos de bytes
    msg = b"123456789"
    crc32_ = crc_mensaje(msg, **CRC32)
    crc16_ccitt_ = crc_mensaje(msg, **CRC16_CCITT)
    crc8_ = crc_mensaje(msg, **CRC8)

    # Simula el módulo
    dut.DIN <= 0
    await RisingEdge(dut.clk)
    for i in range(10):
        dut.DIN <= msg[i]
        await RisingEdge(dut.clk)
    assert dut.CRC_OUT.value == crc32_

    # Compara con modelo bit a bit y ciclo a ciclo según la latencia de la especificación
    crc32_modelo = crc_mensaje(msg, **CRC32)
    for i in range(10):
        if crc32_modelo >> (8 * i) & 0xFF != dut.CRC_OUT.value:
            raise AssertionError(f"Ciclo {i} CRC-32: esperado {crc32_modelo >> (8 * i) & 0xFF:X}, obtenido {dut.CRC_OUT.value:X}")

    crc16_ccitt_modelo = crc_mensaje(msg, **CRC16_CCITT)
    for i in range(5):
        if crc16_ccitt_modelo >> (8 * i) & 0xFF != dut.CRC_OUT.value:
            raise AssertionError(f"Ciclo {i} CRC-16/CCITT: esperado {crc16_ccitt_modelo >> (8 * i) & 0xFF:X}, obtenido {dut.CRC_OUT.value:X}")

    crc8_modelo = crc_mensaje(msg, **CRC8)
    for i in range(5):
        if crc8_modelo >> (8 * i) & 0xFF != dut.CRC_OUT.value:
            raise AssertionError(f"Ciclo {i} CRC-8: esperado {crc8_modelo >> (8 * i) & 0xFF:X}, obtenido {dut.CRC_OUT.value:X}")
