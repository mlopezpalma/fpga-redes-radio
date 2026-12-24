"""Banco cocotb de mediana: cada píxel de salida, bit a bit con modelo.mediana()."""
import random
import sys
from pathlib import Path

import cocotb
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "33a-sobel" / "tb"))
from flujo import arranca, barrido, manda, recoge  # noqa: E402


def lee(dut):
    return dut.pix_s.value.to_unsigned()


async def compara(dut, img, rng=None, hueco=0.0):
    ref = modelo.mediana(img)
    tarea = cocotb.start_soon(recoge(dut, len(ref), lee))
    await manda(dut, barrido(img), rng, hueco)
    out = await tarea
    assert len(out) == len(ref)
    errores = sum(o != r for o, r in zip(out, ref))
    assert errores == 0, f"{errores} píxeles distintos del modelo"


@cocotb.test()
async def foto_con_ruido(dut):
    """La foto de 33a con un 10 % de sal y pimienta (semilla 28)."""
    await arranca(dut)
    await compara(dut, modelo.sal_y_pimienta(modelo.M28A.lee_pgm(), 0.10))


@cocotb.test()
async def aleatoria(dut):
    """Imagen aleatoria de 160 × 12 con un 20 % de huecos (semilla 28)."""
    rng = random.Random(28)
    img = [[rng.randrange(256) for _ in range(160)] for _ in range(12)]
    await arranca(dut)
    await compara(dut, img, rng, 0.2)


@cocotb.test()
async def ceros_y_unos(dut):
    """Principio 0-1: las 512 ventanas binarias (0 y 255) en una imagen de 39 líneas."""
    ventanas = [[255 * ((k >> b) & 1) for b in range(9)] for k in range(512)]
    # cada ventana en tres columnas seguidas de tres líneas, separadas por una columna
    ancho = 160
    img = [[0] * ancho for _ in range(3 * 13)]
    for k, w in enumerate(ventanas):
        bloque, pos = divmod(k, 40)
        for r in range(3):
            for c in range(3):
                img[3 * bloque + r][4 * pos + c] = w[3 * r + c]
    await arranca(dut)
    await compara(dut, img)
