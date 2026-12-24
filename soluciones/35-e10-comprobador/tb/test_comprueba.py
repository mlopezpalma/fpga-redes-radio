"""Banco de la solución 35-e10: 200 tramas de 35a-udp de longitud al azar, la mitad con un error de 1 a 8 bits
seguidos en un sitio al azar (semilla 30); «bueno» debe coincidir con modelo.buena()."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo as M


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(30)
    cocotb.start_soon(Clock(dut.clk, 8, unit="ns").start())
    dut.rst.value, dut.rx_dv.value, dut.rxd.value = 1, 0, 0
    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    dut.rst.value = 0
    malas = 0
    for n in range(200):
        t = bytearray(M.U.trama(bytes(rng.randrange(256) for _ in range(rng.randrange(18, 120))), n))
        if n % 2:
            b = rng.randrange(8 * 8, 8 * len(t))          # tras el preámbulo
            for j in range(rng.randrange(1, 9)):          # ráfaga de hasta 8 bits
                if b + j < 8 * len(t):
                    t[(b + j) // 8] ^= 1 << ((b + j) % 8)
        esperado = M.buena(bytes(t))
        malas += not esperado
        for x in t:
            dut.rx_dv.value, dut.rxd.value = 1, x
            await RisingEdge(dut.clk)
            await Timer(1, unit="ns")
        dut.rx_dv.value = 0
        await RisingEdge(dut.clk)             # fin sube un ciclo después de rx_dv
        await ReadOnly()
        assert int(dut.fin.value) == 1, "falta el pulso de fin"
        assert int(dut.bueno.value) == esperado, f"trama {n}: bueno = {int(dut.bueno.value)}"
        await Timer(1, unit="ns")
        for _ in range(rng.randrange(0, 6)):
            await RisingEdge(dut.clk)
    assert malas >= 90, "el banco debía inyectar errores en la mitad de las tramas"
