"""Banco del adaptador rgmii_tx solo: 2000 bytes al azar con TX_EN y TX_ER (semilla 30) contra modelo.rgmii()."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo as M


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(30)
    cocotb.start_soon(Clock(dut.clk, 8, unit="ns").start())
    dut.rst.value = 1
    dut.txd.value, dut.tx_en.value, dut.tx_er.value = 0, 0, 0
    await RisingEdge(dut.clk)
    await Timer(1, unit="ns")
    dut.rst.value = 0
    for _ in range(2000):
        e = (rng.randrange(256), rng.randrange(2), int(rng.random() < 0.1))
        dut.txd.value, dut.tx_en.value, dut.tx_er.value = e
        await RisingEdge(dut.clk)
        await ReadOnly()
        sal = (int(dut.d_sub.value), int(dut.d_baj.value), int(dut.ctl_sub.value), int(dut.ctl_baj.value))
        assert sal == M.rgmii(*e), f"{e} → {sal}"
        await Timer(1, unit="ns")
