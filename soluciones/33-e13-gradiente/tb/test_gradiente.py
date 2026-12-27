"""Banco del ejercicio 13: gradiente bit a bit con modelo.gradiente() sobre la foto de 33a, una imagen aleatoria con
huecos y un tablero (el gradiente llega a 255)."""
import random
import sys
from pathlib import Path

import cocotb
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "hdl" / "33a-sobel" / "tb"))
from flujo import arranca, barrido, manda, recoge  # noqa: E402


async def compara(dut, img, rng=None, hueco=0.0):
    ref = modelo.gradiente(img)
    tarea = cocotb.start_soon(recoge(dut, len(ref), lambda d: d.pix_s.value.to_unsigned()))
    await manda(dut, barrido(img), rng, hueco)
    out = await tarea
    assert len(out) == len(ref), f"{len(out)} salidas de {len(ref)}"
    assert out == ref, f"{sum(o != r for o, r in zip(out, ref))} píxeles distintos"


@cocotb.test()
async def foto(dut):
    await arranca(dut)
    await compara(dut, modelo.M33A.lee_pgm())


@cocotb.test()
async def aleatoria(dut):
    rng = random.Random(28)
    img = [[rng.randrange(256) for _ in range(160)] for _ in range(12)]
    await arranca(dut)
    await compara(dut, img, rng, 0.25)


@cocotb.test()
async def tablero(dut):
    img = [[255 * ((x // 2 + y // 2) % 2) for x in range(160)] for y in range(6)]
    await arranca(dut)
    await compara(dut, img)
