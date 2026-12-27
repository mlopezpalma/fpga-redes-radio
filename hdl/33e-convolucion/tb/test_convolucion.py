"""Banco cocotb de convolucion: cada píxel, bit a bit con modelo.convolucion(), con los cuatro filtros del capítulo
sobre la foto de 33a (sus salidas, las del RTL, se guardan en evidencia/imagenes/ para las figuras), núcleos al azar
con huecos y un cambio de núcleo entre imágenes."""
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


def guarda_pgm(nombre, pix, ancho):
    """La salida del RTL como PGM (solo con Icarus y en el repositorio del libro, no en las copias del experimento)."""
    if os.environ.get("BANCO_SIM", "icarus") != "icarus" or not (REPO / "herramientas" / "banco.py").is_file() \
            or not (REPO / "evidencia").is_dir():
        return
    IMAGENES.mkdir(exist_ok=True)
    alto = len(pix) // ancho
    (IMAGENES / f"{nombre}.pgm").write_bytes(f"P5\n{ancho} {alto}\n255\n".encode() + bytes(pix))


def programa(dut, k, desp, sesgo):
    for i, c in enumerate(k):
        getattr(dut, f"k{i}").value = modelo.a_byte(c)
    dut.desp.value = desp
    dut.sesgo.value = sesgo


async def compara(dut, img, k, desp, sesgo, rng=None, hueco=0.0):
    ref = modelo.convolucion(img, k, desp, sesgo)
    tarea = cocotb.start_soon(recoge(dut, len(ref), lambda d: d.pix_s.value.to_unsigned()))
    await manda(dut, barrido(img), rng, hueco)
    out = await tarea
    await RisingEdge(dut.clk)   # sale de la fase ReadOnly de recoge()
    assert len(out) == len(ref), f"{len(out)} salidas de {len(ref)}"
    errores = sum(o != r for o, r in zip(out, ref))
    assert errores == 0, f"{errores} píxeles distintos del modelo"
    return out


async def foto(dut, nombre):
    k, d, s = modelo.NUCLEOS[nombre]
    programa(dut, k, d, s)
    await arranca(dut)
    img = modelo.M33A.lee_pgm()
    guarda_pgm(f"33e-{nombre}", await compara(dut, img, k, d, s), len(img[0]))


@cocotb.test()
async def media(dut):
    """La foto con la media de 3 × 3 (57/512 en cada peso)."""
    await foto(dut, "media")


@cocotb.test()
async def gauss(dut):
    """La foto con el gaussiano 1-2-1 (desplazamiento 4)."""
    await foto(dut, "gauss")


@cocotb.test()
async def realce(dut):
    """La foto con el realce (centro 5, cruz −1): satura por arriba y por abajo."""
    await foto(dut, "realce")


@cocotb.test()
async def laplaciano(dut):
    """La foto con el Laplaciano de cruz y sesgo 128."""
    await foto(dut, "laplaciano")


@cocotb.test()
async def nucleos_al_azar(dut):
    """Seis núcleos al azar (coeficientes de −128 a 127, desplazamiento y sesgo al azar) sobre imágenes aleatorias de
    160 × 6 con un 30 % de huecos (semilla 33)."""
    rng = random.Random(33)
    await arranca(dut)
    for s in range(6):
        k, d, b = modelo.nucleo_azar(100 + s)
        programa(dut, k, d, b)
        img = [[rng.randrange(256) for _ in range(160)] for _ in range(6)]
        await compara(dut, img, k, d, b, rng, 0.3)


@cocotb.test()
async def extremos(dut):
    """Todos los pesos a −128 y a 127 sobre un tablero de 0 y 255: la suma llega a sus dos extremos."""
    img = [[255 * ((x + y) % 2) for x in range(160)] for y in range(4)] + [[255] * 160 for _ in range(3)]
    await arranca(dut)
    for k, d, b in (([-128] * 9, 0, 0), ([127] * 9, 15, 0), ([-128] * 9, 15, 255), ([127] * 9, 0, 0)):
        programa(dut, k, d, b)
        await compara(dut, img, k, d, b)
