"""Banco del ejercicio 9: gauss5 bit a bit con modelo.gauss5() sobre la foto de 33a, una imagen aleatoria con huecos
y tres imágenes seguidas (sof_e reinicia la cuenta)."""
import random
import sys
from pathlib import Path

import cocotb
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "hdl" / "33a-sobel" / "tb"))
from flujo import arranca, barrido, manda, recoge  # noqa: E402


async def compara(dut, img, rng=None, hueco=0.0, imagenes=1):
    ref = modelo.gauss5(img) * imagenes
    tarea = cocotb.start_soon(recoge(dut, len(ref), lambda d: d.pix_s.value.to_unsigned()))
    await manda(dut, barrido(img) * imagenes, rng, hueco)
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
async def seguidas(dut):
    rng = random.Random(29)
    img = [[rng.randrange(256) for _ in range(160)] for _ in range(7)]
    await arranca(dut)
    await compara(dut, img, rng, 0.1, imagenes=3)
