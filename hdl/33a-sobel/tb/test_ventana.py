"""Banco cocotb de ventana3x3 sola: los nueve píxeles y «dentro», bit a bit con modelo.ventanas()."""
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
import modelo
from flujo import arranca, barrido, manda, recoge

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

BPP = 8


def lee(dut):
    d = int(dut.dentro.value)
    if not d:
        return 0, None
    v = dut.ventana.value.to_unsigned()
    return 1, [(v >> (k * BPP)) & 0xFF for k in range(9)]


async def compara(dut, img, rng=None, hueco=0.0):
    ref = modelo.ventanas(img)
    tarea = cocotb.start_soon(recoge(dut, len(ref), lee))
    await manda(dut, barrido(img), rng, hueco)
    out = await tarea
    assert len(out) == len(ref)
    malos = [k for k, (o, r) in enumerate(zip(out, ref)) if o != r]
    assert not malos, f"{len(malos)} ventanas distintas; la primera en el píxel {malos[0]}"


@cocotb.test()
async def imagen_real(dut):
    await arranca(dut)
    await compara(dut, modelo.lee_pgm())


@cocotb.test()
async def aleatoria(dut):
    """Imagen aleatoria de 160 × 8 con un 25 % de huecos (semilla 28)."""
    rng = random.Random(28)
    img = [[rng.randrange(256) for _ in range(160)] for _ in range(8)]
    await arranca(dut)
    await compara(dut, img, rng, 0.25)


@cocotb.test()
async def traza_cambio_de_linea(dut):
    """Traza del paso de la línea 1 a la 2: la primera ventana completa sale en la columna 2."""
    img = [[(16 * y + x) % 256 for x in range(160)] for y in range(3)]
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_e.value = 0
    dut.sof_e.value = 0
    dut.rst.value = 0
    nombres = ["val_e", "sof_e", "pix_e", "col", "fila", "val_s", "dentro"]
    t = Traza(dut, nombres, "33a-ventana-linea") if os.environ.get("BANCO_SIM") == "icarus" else None
    dut.rst.value = 1
    for _ in range(2):
        await cocotb.triggers.RisingEdge(dut.clk)
    dut.rst.value = 0
    captura = cocotb.start_soon(t.captura(len(img) * 160 + 6)) if t else None
    tarea = cocotb.start_soon(recoge(dut, 480, lee))
    await manda(dut, barrido(img))
    out = await tarea
    assert [o[0] for o in out] == [r[0] for r in modelo.ventanas(img)]
    if t:
        await captura
        t.guarda()
