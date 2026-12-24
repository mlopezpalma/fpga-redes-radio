"""Banco de 52a-sistolico (N = 4): C bit a bit igual que modelo.producto y ciclos iguales a la fórmula."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock

import modelo
from comun import (aleatorias, compara, dimension, ejecuta, flujo, guarda, latencias,
                   reinicia)

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


@cocotb.test()
async def identidad(dut):
    """A = I: C debe ser B; y B = I: C debe ser A."""
    await reinicia(dut)
    N = dimension(dut)
    rng = random.Random(1)
    _, B = aleatorias(rng, N, N)
    A2, _ = aleatorias(rng, N, N)
    prod = [(np.eye(N, dtype=np.int64), B), (A2, np.eye(N, dtype=np.int64))]
    _, sal = await ejecuta(dut, prod, huecos=[2 * N, 0])
    compara(prod, sal)


@cocotb.test()
async def extremos(dut):
    """K = 256 con −128·−128 y −128·127: el acumulador de 24 bits no desborda."""
    await reinicia(dut)
    N = dimension(dut)
    K = 256
    A = np.full((N, K), -128, dtype=np.int64)
    B = np.full((K, N), -128, dtype=np.int64)
    B[:, 1::2] = 127
    assert modelo.bits_acumulador(8, K) <= 24
    _, sal = await ejecuta(dut, [(A, B)])
    compara([(A, B)], sal)


@cocotb.test()
async def ciclos_aislados(dut):
    """Latencia de productos aislados, K = 1 … 40, frente a K + 2(N − 1) + R."""
    await reinicia(dut)
    Ks, med = await latencias(dut, 47, "52a-ciclos-n4")
    guarda("52a-ciclos-n4", {"N": dimension(dut), "K": Ks, "latencia": med})


@cocotb.test()
async def aleatoria(dut):
    """24 productos seguidos con datos y K al azar (semilla 47): C y ciclos totales."""
    await reinicia(dut)
    Ks, total = await flujo(dut, 47)
    guarda("52a-flujo-n4", {"N": dimension(dut), "K": Ks, "ciclos": total})


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: dos productos de K = 7 seguidos."""
    t = Traza(dut, ["rst", "ent_val", "ent_pri", "ent_ult", "a_col", "b_fila", "sal_val"],
              "52a-sistolico-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(34))
    await reinicia(dut, reloj=False)
    N = dimension(dut)
    rng = random.Random(7)
    prod = [aleatorias(rng, N, 7, 0, 15), aleatorias(rng, N, 7, 0, 15)]
    _, sal = await ejecuta(dut, prod, sobran=16)
    compara(prod, sal)
    await captura
    t.guarda()
