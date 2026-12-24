"""Banco cocotb del generador de chirps: bit a bit con modelo.chirp, con huecos en en."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

M = 1 << modelo.SF


async def ejecuta(dut, simbolos, huecos=0.0, semilla=0, traza=None, ciclos_traza=0):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    rng = random.Random(semilla)
    dut.rst.value = 1
    dut.en.value = 0
    dut.s.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    if traza:
        cocotb.start_soon(traza.captura(ciclos_traza))
    pend = list(simbolos)
    n_sal = len(simbolos) * M
    re, im, ini = [], [], []
    while len(re) < n_sal:
        await FallingEdge(dut.clk)
        if int(dut.val.value):
            re.append(dut.re.value.to_signed())
            im.append(dut.im.value.to_signed())
            ini.append(int(dut.ini.value))
        en = 1 if rng.random() >= huecos else 0
        dut.en.value = en
        dut.s.value = pend[0] if pend else 0
        await Timer(1, unit="ns")
        if int(dut.pide.value) and pend:
            pend.pop(0)
    r_ref, i_ref = modelo.chirp(simbolos)
    re, im = np.array(re[:n_sal]), np.array(im[:n_sal])
    err = int(np.sum(re != r_ref) + np.sum(im != i_ref))
    assert err == 0, f"{err} componentes distintas del modelo"
    assert ini[:n_sal] == [1 if n % M == 0 else 0 for n in range(n_sal)], "ini mal alineada"


@cocotb.test()
async def dirigida(dut):
    """Símbolos de los bordes: 0, 1, M/2, M − 1."""
    await ejecuta(dut, [0, 1, M // 2, M - 1])


@cocotb.test()
async def aleatoria(dut):
    """Doce símbolos al azar (semilla 43) con un 25 % de ciclos sin en."""
    rng = random.Random(43)
    await ejecuta(dut, [rng.randrange(M) for _ in range(12)], huecos=0.25, semilla=43)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: dos símbolos seguidos."""
    t = Traza(dut, ["rst", "en", "pide", "s", "val", "ini", "re:s", "im:s"], "48b-chirp-arranque")
    await ejecuta(dut, [96, 32], traza=t, ciclos_traza=2 * M + 8)
    t.guarda()
