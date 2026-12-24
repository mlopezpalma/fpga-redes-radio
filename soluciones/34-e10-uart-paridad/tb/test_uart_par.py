"""Banco del ejercicio 10 (UART 8E1): bucle txd → rxd y errores de paridad, contra modelo.py."""
import random

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, Edge, First, ReadOnly, RisingEdge
from cocotb.utils import get_sim_time
import modelo

PER = 37


class Banco:
    def __init__(self, dut):
        self.dut, self.rx = dut, []
        cocotb.start_soon(Clock(dut.clk, PER, unit="ns").start())
        cocotb.start_soon(self._mira_rx())

    async def reinicia(self, tx_val=0):
        d = self.dut
        d.rst.value, d.rxd.value, d.tx_val.value, d.tx_dato.value = 1, 1, 0, 0
        await ClockCycles(d.clk, 3)
        d.rst.value, d.tx_val.value = 0, tx_val
        self.t_1, self.ultimo = get_sim_time("ns"), -1
        self.rx.clear()

    def ciclo(self):
        return round((get_sim_time("ns") - self.t_1) / PER) - 1

    async def _mira_rx(self):
        d = self.dut
        while True:
            await First(RisingEdge(d.rx_val), RisingEdge(d.rx_err), RisingEdge(d.rx_err_par))
            await ReadOnly()
            v = int(d.rx_dato.value) if d.rx_val.value else ("par" if d.rx_err_par.value else None)
            self.rx.append((self.ciclo(), v))

    async def espera(self, n):
        if n - 1 > self.ultimo:
            await ClockCycles(self.dut.clk, n - 1 - self.ultimo)
            self.ultimo = n - 1

    async def conduce(self, niveles):
        previo = 1
        for c, v in enumerate(niveles):
            if v != previo:
                await self.espera(c)
                self.dut.rxd.value = v
                previo = v


@cocotb.test()
async def bucle(dut):
    """Cuatro bytes por txd → rxd: vuelven iguales, en los ciclos del modelo."""
    datos = [0x00, 0x01, 0xFE, 0x96]
    n = 4 * 11 * 240 + 600
    b = Banco(dut)
    await b.reinicia(tx_val=1)
    dut.tx_dato.value = datos[0]

    async def eco():
        while True:
            await Edge(dut.txd)
            dut.rxd.value = dut.txd.value
    cocotb.start_soon(eco())
    txd, acept, _ = modelo.simula(n, tx=datos)
    for c, x in acept[1:]:
        await b.espera(c)
        dut.tx_dato.value = x
    await b.espera(acept[-1][0] + 1)
    dut.tx_val.value = 0
    await b.espera(n)
    _, _, rec = modelo.simula(n, rxd=[1] + txd[:-1])
    assert b.rx == rec and [x for _, x in rec] == datos, f"{b.rx} frente a {rec}"


@cocotb.test()
async def paridad(dut):
    """30 bytes al azar (semilla 2910), un tercio con la paridad invertida: rx_err_par en esos y solo en esos."""
    rng = random.Random(2910)
    b = Banco(dut)
    for _ in range(3):
        datos = [rng.randrange(256) | (256 if rng.random() < 1 / 3 else 0) for _ in range(10)]
        T = modelo.periodo_bit() / (1 + rng.uniform(-0.02, 0.02))
        n = int(20 + 10 * 11 * T + 2 * modelo.periodo_bit())
        v = modelo.onda(datos, T, rng.uniform(5, 20), n)
        _, _, rec = modelo.simula(n, rxd=v)
        await b.reinicia()
        await b.conduce(v)
        await b.espera(n)
        assert b.rx == rec, f"{b.rx} frente a {rec}"
        assert [x for _, x in rec] == [("par" if d >> 8 else d) for d in datos]
