"""Banco de la solución 35-e9: tramas con la suma de UDP contra el modelo y contra scapy, que la calcula solo."""
import random
import struct
import zlib

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo as M

U = M.U
try:
    from scapy.all import IP, UDP, Ether, Raw
    SCAPY = True
except ImportError:
    SCAPY = False


def ref_scapy(carga, ident):
    p = (Ether(dst="ff:ff:ff:ff:ff:ff", src="02:00:00:00:00:30") /
         IP(src="192.168.10.30", dst="192.168.10.1", id=ident, flags="DF", ttl=64) /
         UDP(sport=U.PUERTO_SRC, dport=U.PUERTO_DST) / Raw(carga))
    c = bytes(p)
    return U.PREAMBULO + c + struct.pack("<I", zlib.crc32(c))


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 8, unit="ns").start())
    dut.rst.value, dut.escribe.value, dut.envia.value, dut.dir.value, dut.dato.value = 1, 0, 0, 0, 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def una(dut, carga, ident, orden):
    for k in orden:                       # cualquier orden de escritura vale
        dut.escribe.value, dut.dir.value, dut.dato.value = 1, k, carga[k]
        await RisingEdge(dut.clk)
    dut.escribe.value = 0
    dut.envia.value = 1
    await RisingEdge(dut.clk)
    dut.envia.value = 0
    t = []
    for _ in range(400):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.tx_en.value):
            t.append(int(dut.txd.value))
        elif t:
            break
    t = bytes(t)
    assert t == M.trama(carga, ident), f"trama {ident} distinta del modelo"
    if SCAPY:
        assert t == ref_scapy(carga, ident), f"trama {ident} distinta de scapy"
    await RisingEdge(dut.clk)
    while int(dut.ocupado.value):
        await RisingEdge(dut.clk)


@cocotb.test()
async def dirigida(dut):
    await arranca(dut)
    await una(dut, bytes(range(U.LONG)), 0, range(U.LONG))


@cocotb.test()
async def aleatoria(dut):
    """Diez tramas con carga al azar escrita en orden aleatorio (semilla 30)."""
    rng = random.Random(30)
    await arranca(dut)
    for ident in range(10):
        carga = bytes(rng.randrange(256) for _ in range(U.LONG))
        orden = list(range(U.LONG))
        rng.shuffle(orden)
        await una(dut, carga, ident, orden)


@cocotb.test()
async def suma_cero(dut):
    """Carga elegida para que la suma calculada sea 0: debe salir 0xFFFF."""
    await arranca(dut)
    base = bytearray(U.LONG)
    s = M.suma_udp(bytes(base))           # complemento de la suma sin la última palabra
    base[-2:] = s.to_bytes(2, "big")      # sumar s deja la suma en 0xFFFF y el complemento en 0
    assert M.suma_udp(bytes(base)) == 0xFFFF
    await una(dut, bytes(base), 0, range(U.LONG))
