import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge
from random import randint
import struct


@cocotb.test()
async def test_crc(dut):
    # Genera reloj y reset
    clk = Clock(dut.clk, 10, units="ns")  # 100 MHz
    await cocotb.start_soon(clk.start())
    dut.rst.value = 1
    await RisingEdge(dut.clk)
    dut.rst.value = 0

    # Casos límite: mensajes de longitud 0 y 1, y mensaje con CRC incorrecto
    for W in [8, 16, 32]:
        dut.W.value = W
        init = (1 << W) - 1 if W == 32 else 0xFFFF
        xorout = 0 if W == 8 else 0x0000
        dut.INIT.value = init
        dut.XOROUT.value = xorout

        for msg in [[], [0xFF]]:
            await RisingEdge(dut.clk)
            dut.msg_i.value <= struct.pack(f"<{len(msg) // (W // 8)}B", *msg)
            await RisingEdge(dut.clk)

            estado_real = int(dut.estado_o.value.bin(), 2)
            crc_real = int(dut.crc_o.value.bin(), 2)
            residuo_ok_real = int(dut.residuo_ok_o.value.bin(), 2)

            CRC = dict(W=W, POLY=0x07 if W == 8 else 0x1021 if W == 16 else 0x04C11DB7,
                       INIT=init, XOROUT=xorout, REFLEJADO=0)
            esperado = crc_mensaje(msg, **CRC)

            # Compares bit a bit
            for i in range(W):
                assert (esperado >> i) & 1 == ((crc_real >> i) & 1), \
                    f"CRC {W} bits: error en ciclo {i+1}, esperado {esperado >> i & 1:X}, obtenido {(crc_real >> i & 1):X}"

            # Compares ciclo a ciclo
            if W == 8:
                assert esperado == crc_real, \
                    f"CRC 8 bits: error en ciclo 0, esperado {esperado:02X}, obtenido {crc_real:02X}"
            elif W == 16:
                assert esperado == (crc_real >> 8) | ((crc_real & 0xFF) << 8), \
                    f"CRC 16 bits: error en ciclo 0, esperado {esperado:04X}, obtenido {(crc_real >> 8) | ((crc_real & 0xFF) << 8):04X}"
            elif W == 32:
                assert esperado == (crc_real >> 24) | ((crc_real >> 16) & 0xFF00) | \
                                  ((crc_real >> 8) & 0xFF0000) | ((crc_real & 0xFF) << 24), \
                    f"CRC 32 bits: error en ciclo 0, esperado {esperado:08X}, obtenido {(crc_real >> 24) | ((crc_real >> 16) & 0xFF00) | ((crc_real >> 8) & 0xFF0000) | ((crc_real & 0xFF) << 24):08X}"

        # CRC de un mensaje con semilla fija
        for _ in range(100):
            msg = [randint(0, 255)] * (W // 8)
            await RisingEdge(dut.clk)
            dut.msg_i.value <= struct.pack(f"<{len(msg) // (W // 8)}B", *msg)
            await RisingEdge(dut.clk)

            esperado = crc_mensaje(msg, **CRC32)
            assert esperado == int(dut.crc_o.value.bin(), 2), \
                f"CRC con semilla fija: error en ciclo 0, esperado {esperado:08X}, obtenido {(crc_real >> 24) | ((crc_real >> 16) & 0xFF00) | ((crc_real >> 8) & 0xFF0000) | ((crc_real & 0xFF) << 24):08X}"

        # CRC de un mensaje con semilla fija y REFLEJADO
        for _ in range(100):
            msg = [randint(0, 255)] * (W // 8)
            await RisingEdge(dut.clk)
            dut.msg_i.value <= struct.pack(f"<{len(msg) // (W // 8)}B", *msg)
            await RisingEdge(dut.clk)

            esperado = crc_mensaje(msg, REFLEJADO=True, **CRC32)
            assert esperado == int(dut.crc_o.value.bin(), 2), \
                f"CRC con semilla fija y REFLEJADO: error en ciclo 0, esperado {esperado:08X}, obtenido {(crc_real >> 24) | ((crc_real >> 16) & 0xFF00) | ((crc_real >> 8) & 0xFF0000) | ((crc_real & 0xFF) << 24):08X}"

    # CRC de un mensaje con semilla fija (con REFLEJADO)
    msg = [randint(0, 255)] * (W // 8)
    await RisingEdge(dut.clk)
    dut.msg_i.value <= struct.pack(f"<{len(msg) // (W // 8)}B", *msg)
    await RisingEdge(dut.clk)

    esperado = crc_mensaje(msg, REFLEJADO=True, **CRC32)
    assert esperado == int(dut.crc_o.value.bin(), 2), \
        f"CRC de mensaje con semilla fija (con REFLEJADO): error en ciclo 0, esperado {esperado:08X}, obtenido {(crc_real >> 24) | ((crc_real >> 16) & 0xFF00) | ((crc_real >> 8) & 0xFF0000) | ((crc_real & 0xFF) << 24):08X}"

    # CRC de un mensaje con semilla fija (sin REFLEJADO)
    msg = [randint(0, 255)] * (W // 8)
    await RisingEdge(dut.clk)
    dut.msg_i.value <= struct.pack(f"<{len(msg) // (W // 8)}B", *msg)
    await RisingEdge(dut.clk)

    esperado = crc_mensaje(msg, **CRC32)
    assert esperado == int(dut.crc_o.value.bin(), 2), \
        f"CRC de mensaje con semilla fija: error en ciclo 0, esperado {esperado:08X}, obtenido {(crc_real >> 24) | ((crc_real >> 16) & 0xFF00) | ((crc_real >> 8) & 0xFF0000) | ((crc_real & 0xFF) << 24):08X}"
