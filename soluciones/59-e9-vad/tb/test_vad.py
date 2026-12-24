"""Banco del ejercicio 53.9: voz y suma de cada trama, bit a bit contra modelo.py; con el espectrograma de
59a (su modelo) de silencio, una ráfaga de tono y otra vez silencio, y con tramas al azar (semilla 53)."""
import importlib.util
import random
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

import modelo

_s = importlib.util.spec_from_file_location(
    "modelo_59a", Path(__file__).resolve().parents[3] / "hdl" / "59a-espectrograma" / "modelo.py")
ESP = importlib.util.module_from_spec(_s)
_s.loader.exec_module(ESP)


async def ejecuta(dut, tramas, rng=None):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    sal = []
    for t in tramas:
        for b, l in enumerate(t):
            while rng is not None and rng.random() < 0.3:
                await FallingEdge(dut.clk)
                dut.val.value = 0
                if int(dut.val_sal.value):
                    sal.append((int(dut.voz.value), int(dut.s.value)))
            await FallingEdge(dut.clk)
            if int(dut.val_sal.value):
                sal.append((int(dut.voz.value), int(dut.s.value)))
            dut.val.value, dut.b.value, dut.l.value = 1, b, int(l)
    for _ in range(3):
        await FallingEdge(dut.clk)
        dut.val.value = 0
        if int(dut.val_sal.value):
            sal.append((int(dut.voz.value), int(dut.s.value)))
    assert sal == modelo.vad(tramas), "distinto del modelo"
    return sal


@cocotb.test()
async def rafaga(dut):
    """Silencio, 6 tramas de tono de 1 kHz y silencio: voz en la ráfaga y H tramas más."""
    rng = np.random.default_rng(53)
    n = np.arange(20 * 256)
    x = rng.normal(0, 30, len(n))
    x[5 * 256:11 * 256] += 8000 * np.sin(2 * np.pi * 1000 * n[5 * 256:11 * 256] / ESP.FS)
    tramas = ESP.espectrograma(np.round(x).astype(int)).tolist()
    sal = await ejecuta(dut, tramas)
    assert [v for v, _ in sal] == [0] * 5 + [1] * 6 + [1] * modelo.H + [0] * (9 - modelo.H)


@cocotb.test()
async def aleatoria(dut):
    """Cuarenta tramas al azar con un 30 % de ciclos sin dato (semilla 53)."""
    rng = random.Random(53)
    tramas = [[rng.randrange(256) if rng.random() < 0.5 else rng.randrange(40) for _ in range(16)]
              for _ in range(40)]
    await ejecuta(dut, tramas, rng)
