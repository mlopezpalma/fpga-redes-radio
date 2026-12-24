"""Banco cocotb de 59a-espectrograma: cada banda de cada trama, bit a bit contra modelo.py,
y además la física: un tono cae en la banda mel que contiene su frecuencia."""
import os
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

ICARUS = os.environ.get("BANCO_SIM", "icarus") == "icarus"
N, NB = modelo.N, modelo.NB


async def ejecuta(dut, x, hueco=0.0, rng=None, traza=None, ciclos_traza=0):
    """Manda las muestras (más 3 tramas de ceros para vaciar la FFT) y recoge (banda, l, ini)."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ent_val.value = 0
    dut.ent_x.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    if traza:
        cocotb.start_soon(traza.captura(ciclos_traza))
    pend = [int(v) for v in x] + [0] * (3 * N)
    quiere = len(x) // N * NB
    sal = []
    for _ in range(20 * len(pend) + 200):
        await FallingEdge(dut.clk)
        if int(dut.sal_val.value):
            sal.append((int(dut.sal_b.value), int(dut.sal_l.value), int(dut.sal_ini.value)))
        if len(sal) >= quiere:
            break
        if pend and not (rng is not None and rng.random() < hueco):
            dut.ent_val.value = 1
            dut.ent_x.value = pend.pop(0)
        else:
            dut.ent_val.value = 0
    assert len(sal) == quiere, f"solo {len(sal)} de {quiere} bandas"
    return sal


def compara(x, sal):
    ref = modelo.espectrograma(x)
    for i, (b, l, ini) in enumerate(sal):
        t, bb = divmod(i, NB)
        assert b == bb and ini == (bb == 0), f"salida {i}: banda {b}, ini {ini}"
        assert l == ref[t, bb], f"trama {t}, banda {bb}: {l} y el modelo {ref[t, bb]}"
    return ref


@cocotb.test()
async def tonos(dut):
    """Tonos de 300 Hz a 5 kHz: bit a bit y con el máximo en la banda de su frecuencia."""
    fs, frec = modelo.FS, [300, 700, 1500, 3000, 5000]
    n = np.arange(2 * N)
    x = np.concatenate([np.round(12000 * np.sin(2 * np.pi * f * n / fs)).astype(int) for f in frec])
    ref = compara(x, await ejecuta(dut, x))
    for i, f in enumerate(frec):
        b = int(np.searchsorted(modelo.BORDES, f * N / fs, side="right") - 1)
        assert int(np.argmax(ref[2 * i + 1])) == b, f"{f} Hz no cae en la banda {b}"


@cocotb.test()
async def extremos(dut):
    """Silencio, fondo de escala alterno (Nyquist) y un escalón: ceros y saturación del logaritmo."""
    x = [0] * N + [32767 if k % 2 else -32768 for k in range(N)] + [32767] * N + [-32768] * N
    compara(x, await ejecuta(dut, x))


@cocotb.test()
async def aleatoria(dut):
    """Ocho tramas de ruido con niveles al azar (semilla 53) y un 30 % de ciclos sin muestra."""
    rng = random.Random(53)
    x = []
    for _ in range(8):
        a = rng.choice([30, 300, 3000, 30000])
        x += [max(-32768, min(32767, int(rng.gauss(0, a)))) for _ in range(N)]
    compara(x, await ejecuta(dut, x, hueco=0.3, rng=rng))


@cocotb.test()
async def traza_bandas(dut):
    """Un barrido de frecuencia: deja la traza del diagrama de tiempos (con Icarus)."""
    n = np.arange(4 * N)
    f = 200 + 4000 * n / len(n)
    x = np.round(10000 * np.sin(2 * np.pi * np.cumsum(f) / modelo.FS)).astype(int)
    t = None
    if ICARUS:
        t = Traza(dut, ["rst", "ent_val", "ent_x:s", "f_val", "f_k", "v5",
                        "fin6", "sal_val", "sal_b", "sal_l"], "59a-espectrograma")
    compara(x, await ejecuta(dut, x, traza=t, ciclos_traza=3 * N + 120))
    if t:
        t.guarda()
