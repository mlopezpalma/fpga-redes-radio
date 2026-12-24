"""Banco de PRBS31 a 16 bits por ciclo: generador y comprobador contra el modelo."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo


async def bucle(dut, n, inyecta=(), canal=None, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in (dut.gen_en, dut.inyecta, dut.chk_val, dut.chk):
        s.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    gen, chk, pend = [], [], None
    for k in range(n + 2):
        dut.gen_en.value = 1 if k < n else 0
        dut.inyecta.value = 1 if k in inyecta else 0
        dut.chk_val.value = 0 if pend is None else 1
        if pend is not None:
            dut.chk.value = pend
        await RisingEdge(dut.clk)
        await ReadOnly()
        if pend is not None:
            chk.append((dut.err_pal.value.to_unsigned(), dut.errores.value.to_unsigned()))
        pend = None
        if k < n:
            g = dut.gen.value.to_unsigned()
            gen.append(g)
            pend = canal(g) if canal else g
        await Timer(1, unit="ns")
    return gen, chk


@cocotb.test()
async def errores_inyectados(dut):
    iny = (10, 400, 401, 1500)
    gen, chk = await bucle(dut, 2000, inyecta=iny)
    assert gen == modelo.genera(2000, inyecta=iny)
    assert chk == modelo.comprueba(gen)
    assert chk[-1][1] == 3 * len(iny)
    bits = "".join(f"{p:016b}" for p in modelo.genera(2000))
    assert abs(bits.count("1") / len(bits) - 0.5) < 0.01


@cocotb.test()
async def canal_ruidoso(dut):
    """BER de 10⁻³ en el canal (semilla 3110)."""
    rng = random.Random(3110)
    rx = []

    def canal(g):
        for i in range(16):
            if rng.random() < 1e-3:
                g ^= 1 << i
        rx.append(g)
        return g

    gen, chk = await bucle(dut, 3000, canal=canal)
    assert chk == modelo.comprueba(rx)
