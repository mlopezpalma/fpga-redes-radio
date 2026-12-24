"""Banco cocotb de estereo_sad: compara (dentro, disp, sad) de cada píxel con modelo.estereo(), bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for s in ("val_e", "sof_e", "izq_e", "der_e"):
        getattr(dut, s).value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def manda(dut, izq, der, rng=None, hueco=0.0):
    """Un par de píxeles por ciclo; con rng, cada ciclo queda vacío con probabilidad «hueco»."""
    for y in range(len(izq)):
        for x in range(len(izq[0])):
            while rng is not None and rng.random() < hueco:
                dut.val_e.value = 0
                dut.sof_e.value = 0
                await RisingEdge(dut.clk)
            dut.val_e.value = 1
            dut.sof_e.value = int(y == 0 and x == 0)
            dut.izq_e.value = int(izq[y][x])
            dut.der_e.value = int(der[y][x])
            await RisingEdge(dut.clk)
    dut.val_e.value = 0
    dut.sof_e.value = 0


async def recoge(dut, n):
    out = []
    while len(out) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_s.value == 1:
            out.append((int(dut.dentro_s.value), dut.disp_s.value.to_unsigned(),
                        dut.sad_s.value.to_unsigned(), int(dut.sof_s.value)))
    return out


async def compara(dut, pares, rng=None, hueco=0.0):
    """Manda varias imágenes seguidas y compara cada salida con el modelo."""
    ref, sofs = [], []
    for izq, der in pares:
        sofs.append(len(ref))
        ref += modelo.estereo(izq, der, 16)
    tarea = cocotb.start_soon(recoge(dut, len(ref)))
    for izq, der in pares:
        await manda(dut, izq, der, rng, hueco)
    out = await tarea
    malos = [k for k, (o, r) in enumerate(zip(out, ref)) if o[:3] != r]
    assert not malos, f"{len(malos)} salidas distintas; la primera en {malos[0]}: {out[malos[0]]} != {ref[malos[0]]}"
    assert [k for k, o in enumerate(out) if o[3]] == sofs, "sof_s desalineado"
    return out


@cocotb.test()
async def escena(dut):
    """La escena sintética entera (160 × 120, con ruido de 4 niveles), un par por ciclo."""
    izq, der, _ = modelo.escena(sigma=4)
    await arranca(dut)
    await compara(dut, [(izq, der)])


@cocotb.test()
async def con_huecos(dut):
    """La misma escena con un 30 % de ciclos sin píxel (semilla 36): nada avanza sin val_e."""
    izq, der, _ = modelo.escena(sigma=4)
    await arranca(dut)
    await compara(dut, [(izq, der)], random.Random(36), 0.3)


@cocotb.test()
async def aleatoria(dut):
    """Tres pares aleatorios de 160 × 8 seguidos (semilla 36): sof_e reinicia la cuenta."""
    rng = np.random.default_rng(36)
    pares = [(rng.integers(0, 256, (8, 160)), rng.integers(0, 256, (8, 160))) for _ in range(3)]
    await arranca(dut)
    await compara(dut, pares, random.Random(36), 0.1)


@cocotb.test()
async def extremos(dut):
    """Imagen plana (todas las SAD empatan: gana d = 0) y contraste máximo (SAD = 9 · 255)."""
    plana = np.full((5, 160), 77)
    blanca, negra = np.full((5, 160), 255), np.zeros((5, 160), int)
    await arranca(dut)
    out = await compara(dut, [(plana, plana), (blanca, negra)])
    dentro = [o for o in out if o[0]]
    assert dentro[0][1:3] == (0, 0)
    assert dentro[-1][1:3] == (0, 9 * 255)


@cocotb.test()
async def latencia(dut):
    """Ciclos de val_e a val_s y la traza del arranque para el diagrama de tiempos."""
    izq, der, _ = modelo.escena(sigma=4)
    await arranca(dut)
    t = Traza(dut, ["rst", "val_e", "sof_e", "izq_e", "der_e", "val_s", "sof_s", "dentro_s", "disp_s", "sad_s"],
              "41a-estereo-arranque")
    captura = cocotb.start_soon(t.captura(380))   # hasta la fila 2, columna ~40
    tarea = cocotb.start_soon(recoge(dut, 1))
    await RisingEdge(dut.clk)
    t0 = cocotb.utils.get_sim_time("ns")
    cocotb.start_soon(manda(dut, izq[:3], der[:3]))
    await tarea
    ciclos = round((cocotb.utils.get_sim_time("ns") - t0) / 10)
    await captura
    t.guarda()
    assert ciclos == modelo.latencia(16), f"latencia {ciclos}"
