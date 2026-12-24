"""Test del modulo crc_paralelo."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge
from cocotb.utils import get_or_initialize_bus
from random import randint

@cocotb.test()
def test_crc(dut):
    """CRC de 8 bits y 16 bits."""
    # El reloj del puerto clk debe estar en 50 MHz.
    dut.clk <= 0
    cocotb.start_soon(Clock(dut.clk, 20).start())
    
    # Aplicar el reset.
    dut.rst <= 1
    await RisingEdge(dut.clk)
    dut.rst <= 0
    
    # Casos límite (mensajes de longitud 0 y 1).
    crc32 = CRC32.copy()
    crc16_ccitt = CRC16_CCITT.copy()
    
    # Estimulo con mensaje vacío.
    datos = []
    esperado_crc32 = crc_mensaje(datos, **crc32)
    obtenido_crc32 = int(dut.crc.value)
    if esperado_crc32 != obtenido_crc32:
        raise cocotb.AssertionError(f"CRC-32 vacio en ciclo 0: {esperado_crc32:08X} != {obtenido_crc32:08X}")
    
    # Estimulo con un solo bit.
    datos = [0xFF]
    esperado_crc32 = crc_mensaje(datos, **crc32)
    obtenido_crc32 = int(dut.crc.value)
    if esperado_crc32 != obtenido_crc32:
        raise cocotb.AssertionError(f"CRC-32 con un solo bit en ciclo 1: {esperado_crc32:08X} != {obtenido_crc32:08X}")
    
    # Estimulo aleatorio.
    datos = [randint(0, 255) for _ in range(10)]
    esperado_crc32 = crc_mensaje(datos, **crc32)
    obtenido_crc32 = int(dut.crc.value)
    if esperado_crc32 != obtenido_crc32:
        raise cocotb.AssertionError(f"CRC-32 aleatorio en ciclo {len(datos)+1}: {esperado_crc32:08X} != {obtenido_crc32:08X}")
    
    # CRC-16/CCITT.
    datos = [0x12, 0x34]
    esperado_crc16_ccitt = crc_mensaje(datos, **crc16_ccitt)
    obtenido_crc16_ccitt = int(dut.crc.value)
    if esperado_crc16_ccitt != obtenido_crc16_ccitt:
        raise cocotb.AssertionError(f"CRC-16/CCITT en ciclo {len(datos)+1}: {esperado_crc16_ccitt:04X} != {obtenido_crc16_ccitt:04X}")

