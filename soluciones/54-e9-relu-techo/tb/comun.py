"""Piezas comunes de los bancos de 54a: reloj, configuración, memoria externa de pesos e inferencia."""
import os

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
from cocotb.utils import get_sim_time

import modelo

ICARUS = os.environ.get("BANCO_SIM", "icarus") == "icarus"


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("cfg_we", "cfg_dir", "cfg_dato", "ent_val", "ent_dato", "mem_acepta", "mem_val", "mem_dato"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


class MemoriaExterna:
    """La memoria de pesos del banco: acepta peticiones (con probabilidad `pacepta`) y devuelve las
    ráfagas con la latencia y el ritmo de modelo.Memoria. Cuenta las burbujas del cálculo."""

    def __init__(self, dut, latencia=1, cada=1, pacepta=1.0, rng=None):
        self.dut, self.rng, self.pacepta = dut, rng, pacepta
        self.mem = modelo.Memoria([], latencia, cada)
        self.burbujas = 0
        cocotb.start_soon(self.corre())

    def programa(self, palabras, latencia=None, cada=None):
        self.mem.pal = palabras
        if latencia is not None:
            self.mem.L = latencia
        if cada is not None:
            self.mem.cada = cada
        self.burbujas = 0

    async def corre(self):
        t, pide, acepta = 0, 0, 0
        while True:
            await RisingEdge(self.dut.clk)
            t += 1
            if pide and acepta:                     # aceptada en este flanco
                self.mem.acepta(t, int(self.dut.mem_dir.value), int(self.dut.mem_lon.value))
            w = self.mem.dato(t + 1)                # la que se captura en el flanco siguiente
            self.dut.mem_val.value = int(w is not None)
            self.dut.mem_dato.value = w or 0
            acepta = int(self.rng is None or self.rng.random() < self.pacepta)
            self.dut.mem_acepta.value = acepta
            await ReadOnly()
            pide = int(self.dut.mem_pide.value)
            self.burbujas += int(self.dut.espera.value)


async def configura(dut, prog):
    await RisingEdge(dut.clk)
    for a, v in modelo.escrituras(prog):
        dut.cfg_we.value, dut.cfg_dir.value, dut.cfg_dato.value = 1, a, v
        await RisingEdge(dut.clk)
    dut.cfg_we.value = 0


async def infiere(dut, x, rng=None, hueco=0.0):
    """Manda una entrada cuando listo = 1 y devuelve (clase, punt, ciclos desde la última palabra)."""
    while True:
        await ReadOnly()
        if int(dut.listo.value):
            break
        await RisingEdge(dut.clk)
    await RisingEdge(dut.clk)
    for pal in modelo.palabras_entrada(x):
        while rng is not None and rng.random() < hueco:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value, dut.ent_dato.value = 1, pal
        await RisingEdge(dut.clk)
    dut.ent_val.value = 0
    t0 = get_sim_time("ns")
    await RisingEdge(dut.val_sal)
    await ReadOnly()
    r = (int(dut.clase.value), dut.punt.value.to_signed(), round((get_sim_time("ns") - t0) / 10))
    await RisingEdge(dut.clk)
    return r


async def compara(dut, capas, X, mem, rng=None, hueco=0.0):
    """Cada entrada por el motor, bit a bit contra modelo.red. Devuelve [(clase, ciclos, burbujas)]."""
    clase, punt, _ = modelo.red(X, capas)
    salida = []
    for n, x in enumerate(X):
        mem.burbujas = 0
        c, p, ci = await infiere(dut, x, rng, hueco)
        assert (c, p) == (clase[n], punt[n]), f"entrada {n}: ({c}, {p}) y el modelo ({clase[n]}, {punt[n]})"
        salida.append((c, ci, mem.burbujas))
    return salida
