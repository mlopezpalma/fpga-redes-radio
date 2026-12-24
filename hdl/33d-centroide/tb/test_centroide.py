"""Banco cocotb de centroide: los momentos y la caja de cada imagen, bit a bit con modelo.momentos()."""
import importlib.util
import random
import sys
from pathlib import Path

import cocotb
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "33a-sobel" / "tb"))
from flujo import arranca, barrido, manda  # noqa: E402

_spec = importlib.util.spec_from_file_location(
    "modelo_33a", Path(__file__).resolve().parents[2] / "33a-sobel" / "modelo.py")
M28A = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M28A)
SALIDAS = ["n", "sx", "sy", "xmin", "xmax", "ymin", "ymax"]


async def resultados(dut, k, out):
    while len(out) < k:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.listo.value == 1:
            out.append(tuple(getattr(dut, s).value.to_unsigned() for s in SALIDAS))


async def compara(dut, imagenes, umbral, rng=None, hueco=0.0):
    dut.umbral.value = umbral
    out = []
    tarea = cocotb.start_soon(resultados(dut, len(imagenes) + 1, out))
    pix = [p for img in imagenes for p in barrido(img)] + [(1, 0)]   # un sof final cierra la última
    await manda(dut, pix, rng, hueco)
    await tarea
    await RisingEdge(dut.clk)   # sale de la fase de solo lectura
    ref = [modelo.momentos(img, umbral) for img in imagenes]
    assert out[0][0] == 0, "la primera entrega tras el reset debe estar vacía"
    for k, (o, r) in enumerate(zip(out[1:], ref)):
        assert o == r, f"imagen {k}: {o} en vez de {r}"


@cocotb.test()
async def seguimiento(dut):
    """Ocho imágenes con un disco que se mueve (modelo.escena), con un 10 % de huecos (semilla 28)."""
    imgs = [modelo.escena(*modelo.trayectoria(k), semilla=k) for k in range(8)]
    await arranca(dut)
    await compara(dut, imgs, 128, random.Random(28), 0.1)


@cocotb.test()
async def foto(dut):
    """La foto de 33a con umbrales de 100 y de 200, y una imagen negra (sin objeto)."""
    img = M28A.lee_pgm()
    await arranca(dut)
    await compara(dut, [img, [[0] * 160 for _ in range(120)]], 200)
    await compara(dut, [img], 100)


@cocotb.test()
async def aleatoria(dut):
    """Cinco imágenes aleatorias y umbrales al azar (semilla 28)."""
    rng = random.Random(28)
    imgs = [[[rng.randrange(256) for _ in range(160)] for _ in range(120)] for _ in range(5)]
    await arranca(dut)
    await compara(dut, imgs, rng.randrange(256), rng, 0.05)
