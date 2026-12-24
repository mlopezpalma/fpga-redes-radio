"""Banco cocotb de sobel: compara cada píxel de salida con modelo.sobel(), bit a bit."""
import random

import cocotb
import modelo
from flujo import arranca, barrido, manda, recoge


def lee(dut):
    return dut.pix_s.value.to_unsigned(), int(dut.sof_s.value)


async def compara(dut, img, rng=None, hueco=0.0, imagenes=1):
    ref = modelo.sobel(img) * imagenes
    pix = barrido(img) * imagenes
    tarea = cocotb.start_soon(recoge(dut, len(ref), lee))
    await manda(dut, pix, rng, hueco)
    out = await tarea
    errores = sum(o[0] != r for o, r in zip(out, ref))
    sofs = [k for k, o in enumerate(out) if o[1]]
    assert len(out) == len(ref), f"{len(out)} salidas de {len(ref)}"
    assert errores == 0, f"{errores} píxeles distintos del modelo"
    assert sofs == [k * len(pix) // imagenes for k in range(imagenes)], f"sof_s en {sofs[:4]}"


@cocotb.test()
async def imagen_real(dut):
    """La foto de prueba entera (160 × 120, CC0), un píxel por ciclo."""
    await arranca(dut)
    await compara(dut, modelo.lee_pgm())


@cocotb.test()
async def con_huecos(dut):
    """La misma foto con un 30 % de ciclos sin píxel (semilla 28): la ventana espera."""
    await arranca(dut)
    await compara(dut, modelo.lee_pgm(), random.Random(28), 0.3)


@cocotb.test()
async def aleatoria(dut):
    """Tres imágenes aleatorias de 160 × 10 seguidas (semilla 28): sof_e reinicia la cuenta."""
    rng = random.Random(28)
    img = [[rng.randrange(256) for _ in range(160)] for _ in range(10)]
    await arranca(dut)
    await compara(dut, img, rng, 0.1, imagenes=3)


@cocotb.test()
async def saturacion(dut):
    """Un escalón de 0 a 255 y un tablero: |Gx| + |Gy| llega a 1020 y se satura a 255."""
    img = [[255 * (x >= 80) for x in range(160)] for _ in range(4)]
    img += [[255 * ((x // 3 + y // 3) % 2) for x in range(160)] for y in range(4)]
    await arranca(dut)
    await compara(dut, img)
