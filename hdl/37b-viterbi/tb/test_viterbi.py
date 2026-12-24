"""Banco cocotb de 37b-viterbi: cada bit decodificado, con su posición y en su orden, contra modelo.py."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

M = modelo


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("inicio", "val_ent", "r0", "r1", "fin"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def trama(dut, r0s, r1s, huecos=0.0, rng=None):
    """Manda una trama de símbolos blandos y recoge las parejas (posición, bit) que salen."""
    dut.inicio.value = 1
    await RisingEdge(dut.clk)
    dut.inicio.value = 0
    for a, b in zip(r0s, r1s):
        while rng is not None and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.val_ent.value, dut.r0.value, dut.r1.value = 1, a, b
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    dut.fin.value = 1
    await RisingEdge(dut.clk)
    dut.fin.value = 0
    sal = []
    for _ in range(len(r0s) + 10):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.val_sal.value):
            sal.append((dut.pos_sal.value.to_unsigned(), int(dut.bit_sal.value)))
    await Timer(1, unit="ns")
    assert int(dut.ocupado.value) == 0
    return sal


def ruido(info, ebn0_db, rng, q=M.Q):
    """Codifica la información con sus colas y devuelve símbolos blandos con ruido gaussiano (BPSK)."""
    c = M.codifica(info + [0] * (M.K - 1))
    sigma = math.sqrt(1 / (2 * 0.5 * 10 ** (ebn0_db / 10)))    # tasa 1/2, energía de símbolo 1
    r = [[M.cuantifica(1 - 2 * b + rng.gauss(0, sigma), q) for b in par] for par in c]
    return [a for a, _ in r], [b for _, b in r]


@cocotb.test()
async def sin_ruido(dut):
    """Símbolos limpios: devuelve la información exacta, de la última posición a la primera."""
    await arranca(dut)
    rng = random.Random(5)
    info = [rng.getrandbits(1) for _ in range(100)]
    c = M.codifica(info + [0] * (M.K - 1))
    r0, r1 = [M.LMAX * a for a, _ in c], [M.LMAX * b for _, b in c]
    sal = await trama(dut, r0, r1)
    assert sal == M.viterbi(r0, r1)
    assert [p for p, _ in sal] == list(range(99, -1, -1))
    assert [b for _, b in reversed(sal)] == info


@cocotb.test()
async def corrige(dut):
    """Cuatro símbolos invertidos y separados: el código (distancia libre 10) los corrige todos."""
    await arranca(dut)
    rng = random.Random(6)
    info = [rng.getrandbits(1) for _ in range(120)]
    c = M.codifica(info + [0] * (M.K - 1))
    r0, r1 = [M.LMAX * a for a, _ in c], [M.LMAX * b for _, b in c]
    for k in (10, 40, 70, 100):
        r0[k] = M.LMAX - r0[k]
    sal = await trama(dut, r0, r1)
    assert sal == M.viterbi(r0, r1)
    assert [b for _, b in reversed(sal)] == info


@cocotb.test()
async def trama_maxima(dut):
    """La trama más larga que cabe en la BRAM: 2^A pasos, con ruido a 3 dB."""
    await arranca(dut)
    rng = random.Random(8)
    info = [rng.getrandbits(1) for _ in range((1 << M.A) - (M.K - 1))]
    r0, r1 = ruido(info, 3.0, rng)
    assert await trama(dut, r0, r1) == M.viterbi(r0, r1)


@cocotb.test()
async def aleatoria(dut):
    """Doce tramas de 8 a 300 bits a Eb/N0 de 0 a 6 dB (semilla 32), con un 10 % de huecos."""
    await arranca(dut)
    rng = random.Random(32)
    for _ in range(12):
        info = [rng.getrandbits(1) for _ in range(rng.randrange(8, 300))]
        r0, r1 = ruido(info, rng.uniform(0, 6), rng)
        assert await trama(dut, r0, r1, 0.1, rng) == M.viterbi(r0, r1)


@cocotb.test()
async def rastreo(dut):
    """Traza para el diagrama de tiempos: una trama corta de 6 bits de información y 6 de cola."""
    await arranca(dut)
    t = Traza(dut, ["inicio", "val_ent", "r0", "r1", "fin", "ocupado", "val_sal", "pos_sal", "bit_sal"],
              "37b-viterbi-rastreo")
    captura = cocotb.start_soon(t.captura(30))
    await RisingEdge(dut.clk)
    info = [1, 0, 1, 1, 0, 0]
    c = M.codifica(info + [0] * (M.K - 1))
    r0, r1 = [M.LMAX * a for a, _ in c], [M.LMAX * b for _, b in c]
    r0[3] = 4                                   # un símbolo dudoso
    sal = await trama(dut, r0, r1)
    assert sal == M.viterbi(r0, r1)
    await captura
    t.guarda()
