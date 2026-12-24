"""Banco cocotb del lazo de Costas: compara cada salida con el modelo, ciclo a ciclo, y comprueba el enganche."""
import cmath
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


def reloj(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())


async def reset(dut):
    await FallingEdge(dut.clk)
    dut.rst.value = 1
    dut.ent_i.value = 0
    dut.ent_q.value = 0
    for _ in range(10):   # la cadena del NCO, sin reset, se llena con la fase 0
        await FallingEdge(dut.clk)
    dut.rst.value = 0


async def compara(dut, xi, xq, fcw0=0, qpsk=0, traza=None):
    """Envía una muestra por ciclo y compara sal_i, sal_q, err y frec con el modelo."""
    dut.qpsk.value = qpsk
    dut.fcw0.value = fcw0
    await reset(dut)
    c = modelo.Costas()
    errores, frec = 0, []
    for a, b in zip(xi, xq):
        dut.ent_i.value = a
        dut.ent_q.value = b
        await RisingEdge(dut.clk)
        await ReadOnly()
        ref = c.paso(a, b, fcw0, qpsk)
        hw = (dut.sal_i.value.to_signed(), dut.sal_q.value.to_signed(),
              dut.err.value.to_signed(), dut.frec.value.to_signed())
        errores += hw != ref
        frec.append(hw[3])
        if traza:
            traza.muestra()
        await FallingEdge(dut.clk)
    assert errores == 0, f"{errores} ciclos distintos del modelo"
    return frec


def comprueba_frecuencia(frec, df):
    """Física: el integrador acaba guardando el desvío de frecuencia, en unidades de FCW."""
    media = sum(frec[-500:]) / 500 / 2**32
    assert abs(media - df) < 2e-4, f"frecuencia estimada {media:.6f} frente a {df}"


@cocotb.test()
async def bpsk_enganche(dut):
    reloj(dut)
    xi, xq, _ = modelo.senal(3000, 0.002, 0.7, ruido=30)
    comprueba_frecuencia(await compara(dut, xi, xq), 0.002)


@cocotb.test()
async def qpsk_enganche(dut):
    reloj(dut)
    xi, xq, _ = modelo.senal(3000, -0.0015, 2.0, ruido=30, qpsk=1, semilla=7)
    comprueba_frecuencia(await compara(dut, xi, xq, qpsk=1), -0.0015)


@cocotb.test()
async def con_portadora(dut):
    """Portadora en 0,1·f_s: fcw0 la sintoniza y el lazo corrige el resto (+0,001)."""
    reloj(dut)
    fcw0 = round(0.1 * 2**32)
    xi, xq, _ = modelo.senal(3000, 0.101, 0.3, ruido=20, semilla=3)
    comprueba_frecuencia(await compara(dut, xi, xq, fcw0=fcw0), 0.001)


@cocotb.test()
async def aleatoria(dut):
    """Cuatro casos al azar (semilla 42): desvío, fase, ruido y modo."""
    reloj(dut)
    rng = random.Random(42)
    for _ in range(4):
        df = rng.uniform(-0.002, 0.002)
        q = rng.randrange(2)
        xi, xq, _ = modelo.senal(1500, df, rng.uniform(0, 2 * math.pi), ruido=rng.uniform(0, 60),
                                 qpsk=q, semilla=rng.randrange(1000))
        await compara(dut, xi, xq, qpsk=q)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: portadora sin modular (todos los bits a 1) con un desvío de
    0,002 ciclos/muestra, para que se vea el giro."""
    reloj(dut)
    t = Traza(dut, ["rst", "ent_i:s", "sal_i:s", "sal_q:s", "err:s", "frec:s"], "47a-costas-arranque")
    x = [1024 * cmath.exp(1j * (2 * math.pi * 0.002 * k + 0.7)) for k in range(400)]
    xi, xq = [round(v.real) for v in x], [round(v.imag) for v in x]
    await compara(dut, xi, xq, traza=t)
    t.guarda()
