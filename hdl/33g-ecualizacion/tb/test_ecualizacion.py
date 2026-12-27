"""Banco cocotb de ecualizacion: cada píxel, bit a bit con modelo.ecualizacion(). La foto de 33a con poco contraste
dos veces (la segunda sale ecualizada con la tabla de la primera), la tabla gamma cargada por los puertos, imágenes
aleatorias con huecos, y que listo_e baja el tiempo justo. Las salidas del RTL se guardan en evidencia/imagenes/."""
import os
import random
import sys
from pathlib import Path

import cocotb
import modelo
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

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


async def arranca(dut, modo=0):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_e.value = 0
    dut.sof_e.value = 0
    dut.pix_e.value = 0
    dut.modo.value = modo
    dut.tabla_we.value = 0
    dut.tabla_dir.value = 0
    dut.tabla_dato.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def espera_listo(dut):
    await ReadOnly()
    while dut.listo_e.value != 1:
        await RisingEdge(dut.clk)
        await ReadOnly()
    await RisingEdge(dut.clk)


async def manda(dut, imagenes, rng=None, hueco=0.0):
    """Un píxel por ciclo con listo_e = 1; con rng, ciclos vacíos al azar. Cuenta los ciclos con listo_e = 0."""
    parado = 0
    for img in imagenes:
        for k, p in enumerate(v for fila in img for v in fila):
            while True:
                await ReadOnly()
                listo = dut.listo_e.value == 1
                await RisingEdge(dut.clk)   # el valor se pone tras el flanco, para el flanco siguiente
                if listo and not (rng is not None and rng.random() < hueco):
                    break
                parado += not listo
                dut.val_e.value = 0
            dut.val_e.value = 1
            dut.sof_e.value = int(k == 0)
            dut.pix_e.value = p
        await RisingEdge(dut.clk)
        dut.val_e.value = 0
        dut.sof_e.value = 0
    dut.val_e.value = 0
    return parado


async def recoge(dut, n):
    out, fines = [], 0
    for _ in range(10_000_000):
        await RisingEdge(dut.clk)
        await ReadOnly()
        fines += int(dut.fin.value)
        if dut.val_s.value == 1:
            out.append(dut.pix_s.value.to_unsigned())
            if len(out) == n:
                break
    return out, fines


async def compara(dut, imagenes, modo=0, tabla=None, rng=None, hueco=0.0):
    ref = modelo.ecualizacion(imagenes, modo, tabla)
    await espera_listo(dut)
    tarea = cocotb.start_soon(recoge(dut, len(ref)))
    parado = await manda(dut, imagenes, rng, hueco)
    out, fines = await tarea
    for _ in range(modelo.RECORRIDO):   # el recorrido de la última imagen
        await RisingEdge(dut.clk)
    assert len(out) == len(ref), f"{len(out)} salidas de {len(ref)}"
    errores = sum(o != r for o, r in zip(out, ref))
    assert errores == 0, f"{errores} píxeles distintos del modelo"
    return out, parado


@cocotb.test()
async def foto_ecualizada(dut):
    """La foto de 33a con poco contraste (de 70 a 150) dos veces: la segunda sale con la tabla de la primera."""
    await arranca(dut)
    img = modelo.bajo_contraste(modelo.M33A.lee_pgm())
    out, parado = await compara(dut, [img, img])
    n, ancho = len(img) * len(img[0]), len(img[0])
    guarda_pgm("33g-entrada", out[:n], ancho)
    guarda_pgm("33g-ecualizada", out[n:], ancho)
    # entre las dos imágenes, listo_e = 0 durante el recorrido de las 256 casillas
    assert 256 <= parado <= modelo.RECORRIDO, f"listo_e a 0 durante {parado} ciclos"
    if os.environ.get("BANCO_SIM", "icarus") == "icarus" and IMAGENES.is_dir():
        (IMAGENES / "33g-parado.json").write_text(f'{{"parado": {parado}}}\n')


@cocotb.test()
async def gamma(dut):
    """Modo 1: la tabla gamma 0,5 cargada por tabla_we; la foto sale por ella y la tabla no cambia entre imágenes."""
    await arranca(dut, modo=1)
    await espera_listo(dut)
    t = modelo.gamma(0.5)
    for k, v in enumerate(t):
        dut.tabla_we.value, dut.tabla_dir.value, dut.tabla_dato.value = 1, k, v
        await RisingEdge(dut.clk)
    dut.tabla_we.value = 0
    img = modelo.bajo_contraste(modelo.M33A.lee_pgm())
    out, _ = await compara(dut, [img, img], modo=1, tabla=t)
    guarda_pgm("33g-gamma", out[:len(img) * len(img[0])], len(img[0]))


@cocotb.test()
async def aleatorias(dut):
    """Cuatro imágenes aleatorias de 160 × 120 seguidas con un 20 % de huecos (semilla 33): cada una sale con la tabla
    de la anterior."""
    rng = random.Random(33)
    await arranca(dut)
    imgs = []
    for k in range(4):
        lo = rng.randrange(0, 128)
        hi = lo + rng.randrange(8, 128)
        imgs.append([[rng.randrange(lo, hi) for _ in range(160)] for _ in range(120)])
    await compara(dut, imgs, rng=rng, hueco=0.2)


@cocotb.test()
async def constante(dut):
    """Una imagen constante (toda en 200) y otra aleatoria: la CDF salta de 0 a N en una casilla."""
    rng = random.Random(7)
    await arranca(dut)
    imgs = [[[200] * 160 for _ in range(120)], [[rng.randrange(256) for _ in range(160)] for _ in range(120)]]
    await compara(dut, imgs)
