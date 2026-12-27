"""Banco cocotb de morfologia: cada píxel, bit a bit con modelo.morfologia(), en los tres modos sobre la foto de 33a
con motas, la apertura y el cierre en dos pasadas (la salida del RTL de la primera es la entrada de la segunda), las
512 ventanas binarias y una imagen aleatoria con huecos. Las salidas del RTL de la foto se guardan en
evidencia/imagenes/ para las figuras."""
import os
import random
import sys
from pathlib import Path

import cocotb
import modelo
from cocotb.triggers import RisingEdge

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "33a-sobel" / "tb"))
from flujo import arranca, barrido, manda, recoge  # noqa: E402

REPO = Path(__file__).resolve().parents[3]
IMAGENES = REPO / "evidencia" / "imagenes"
FOTO_P, FOTO_UMBRAL = 0.06, 100   # motas de la foto (6 %, mitad blancas y mitad negras) y umbral


def guarda_pgm(nombre, pix, ancho):
    """La salida del RTL como PGM (solo con Icarus y en el repositorio del libro, no en las copias del experimento)."""
    if os.environ.get("BANCO_SIM", "icarus") != "icarus" or not (REPO / "herramientas" / "banco.py").is_file() \
            or not (REPO / "evidencia").is_dir():
        return
    IMAGENES.mkdir(exist_ok=True)
    alto = len(pix) // ancho
    (IMAGENES / f"{nombre}.pgm").write_bytes(f"P5\n{ancho} {alto}\n255\n".encode() + bytes(pix))


async def pasa(dut, img, umbral, modo, rng=None, hueco=0.0):
    dut.umbral.value = umbral
    dut.modo.value = modo
    ref = modelo.morfologia(img, umbral, modo)
    tarea = cocotb.start_soon(recoge(dut, len(ref), lambda d: d.pix_s.value.to_unsigned()))
    await manda(dut, barrido(img), rng, hueco)
    out = await tarea
    await RisingEdge(dut.clk)   # sale de la fase ReadOnly de recoge()
    assert len(out) == len(ref), f"{len(out)} salidas de {len(ref)}"
    errores = sum(o != r for o, r in zip(out, ref))
    assert errores == 0, f"modo {modo}: {errores} píxeles distintos del modelo"
    return out


def foto():
    return modelo.motas(modelo.M33A.lee_pgm(), FOTO_P)


@cocotb.test()
async def tres_modos(dut):
    """La foto con motas: umbral, erosión y dilatación."""
    await arranca(dut)
    img = foto()
    for modo, nombre in ((0, "umbral"), (1, "erosion"), (2, "dilatacion")):
        guarda_pgm(f"33f-{nombre}", await pasa(dut, img, FOTO_UMBRAL, modo), len(img[0]))


@cocotb.test()
async def apertura_y_cierre(dut):
    """Dos pasadas por el RTL: erosión y dilatación (apertura), y dilatación y erosión (cierre)."""
    await arranca(dut)
    img = foto()
    for m1, m2, nombre in ((1, 2, "apertura"), (2, 1, "cierre")):
        a = await pasa(dut, img, FOTO_UMBRAL, m1)
        b = await pasa(dut, modelo.filas(a, len(img[0])), 127, m2)
        assert b == modelo.dos_pasadas(img, FOTO_UMBRAL, m1, m2)
        guarda_pgm(f"33f-{nombre}", b, len(img[0]))


@cocotb.test()
async def ventanas_binarias(dut):
    """Las 512 ventanas de 0 y 255, en erosión y en dilatación: cada combinación de los nueve bits."""
    ancho = 160
    img = [[0] * ancho for _ in range(3 * 13)]
    for k in range(512):
        bloque, pos = divmod(k, 40)
        for r in range(3):
            for c in range(3):
                img[3 * bloque + r][4 * pos + c] = 255 * ((k >> (3 * r + c)) & 1)
    await arranca(dut)
    for modo in (1, 2, 3):
        await pasa(dut, img, 200, modo)


@cocotb.test()
async def aleatoria(dut):
    """Tres imágenes aleatorias de 160 × 8 con umbral y modo al azar y un 30 % de huecos (semilla 33)."""
    rng = random.Random(33)
    await arranca(dut)
    for _ in range(3):
        img = [[rng.randrange(256) for _ in range(160)] for _ in range(8)]
        await pasa(dut, img, rng.randrange(256), rng.randrange(4), rng, 0.3)
