"""Banco cocotb de 55a-conv2d (top cnn): cada capa, bit a bit con modelo.capas().

Imágenes reales de MNIST (tb/mnist16.npz, las 16 primeras del conjunto de prueba) y una
pareja aleatoria con huecos (semilla 49). Compara las cuatro salidas en flujo (conv1,
máximo 1, conv2 y máximo 2) y la clase que da la densa sobre las características del HDL.
"""
import os
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

S = modelo.SEPARACION
R = modelo.carga_red()
SALIDAS = (("c1", "c1_val", "c1_pix", 4), ("p1", "p1_val", "p1_pix", 4),
           ("c2", "c2_val", "c2_pix", 8), ("p2", "val_s", "pix_s", 8))


def mnist():
    d = np.load(Path(modelo.AQUI) / "tb" / "mnist16.npz")
    return d["x"].astype(np.int64), d["y"]


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_e.value = 0
    dut.sof_e.value = 0
    dut.pix_e.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def manda(dut, imgs, rng=None, hueco=0.0):
    """Un píxel cada S ciclos; con rng, cada píxel espera además ciclos vacíos al azar."""
    for img in imgs:
        for y in range(img.shape[0]):
            for x in range(img.shape[1]):
                dut.val_e.value = 1
                dut.sof_e.value = int(y == 0 and x == 0)
                dut.pix_e.value = int(img[y, x])
                await RisingEdge(dut.clk)
                dut.val_e.value = 0
                dut.sof_e.value = 0
                extra = 0
                while rng is not None and rng.random() < hueco:
                    extra += 1
                for _ in range(S - 1 + extra):
                    await RisingEdge(dut.clk)


async def vigila(dut, salidas, fin):
    """Guarda (sof, canales) de cada salida válida de las cuatro capas."""
    while not fin["listo"]:
        await RisingEdge(dut.clk)
        await ReadOnly()
        for nombre, val, pix, c in SALIDAS:
            if getattr(dut, val).value == 1:
                v = getattr(dut, pix).value.to_unsigned()
                sof = int(dut.sof_s.value) if nombre == "p2" else None
                salidas[nombre].append((sof, [(v >> (8 * k)) & 0xFF for k in range(c)]))


async def ejecuta(dut, imgs, rng=None, hueco=0.0):
    salidas = {n: [] for n, *_ in SALIDAS}
    fin = {"listo": False}
    tarea = cocotb.start_soon(vigila(dut, salidas, fin))
    await manda(dut, imgs, rng, hueco)
    for _ in range(200):
        await RisingEdge(dut.clk)
    fin["listo"] = True
    await tarea
    return salidas


def compara(salidas, imgs):
    """Compara capa a capa; devuelve las clases que da la densa sobre la salida del HDL."""
    clases = []
    for i, img in enumerate(imgs):
        ref = modelo.capas(R, img)
        for nombre, _, _, c in SALIDAS:
            r = ref[nombre].reshape(-1, c)
            hw = salidas[nombre][i * len(r):(i + 1) * len(r)]
            assert len(hw) == len(r), f"imagen {i}, {nombre}: {len(hw)} salidas, se esperaban {len(r)}"
            malos = [k for k, (_, v) in enumerate(hw) if v != list(r[k])]
            assert not malos, f"imagen {i}, {nombre}: {len(malos)} píxeles distintos, el primero el {malos[0]}"
            if nombre == "p2":
                assert [s for s, _ in hw] == [1] + [0] * (len(r) - 1), "sof_s mal colocado"
                p2 = np.array([v for _, v in hw]).reshape(ref["p2"].shape)
                clases.append(modelo.densa(R, p2))
    total = sum(len(modelo.capas(R, img)[n].reshape(-1, c)) for img in imgs for n, _, _, c in SALIDAS)
    assert sum(len(v) for v in salidas.values()) == total, "sobran salidas"
    return clases


@cocotb.test()
async def mnist_reales(dut):
    """Las 16 primeras imágenes de prueba de MNIST, seguidas, a un píxel cada S ciclos."""
    x, y = mnist()
    await arranca(dut)
    salidas = await ejecuta(dut, x)
    clases = compara(salidas, x)
    assert clases == [int(c) for c in modelo.clasifica(R, x)]
    aciertos = sum(int(c == e) for c, e in zip(clases, y))
    dut._log.info(f"clases del HDL: {clases}; aciertos {aciertos} de {len(y)}")


@cocotb.test()
async def aleatoria(dut):
    """Dos imágenes aleatorias seguidas con huecos al azar (semilla 49)."""
    rng = random.Random(49)
    imgs = np.array([[[rng.randrange(256) for _ in range(28)] for _ in range(28)] for _ in range(2)])
    await arranca(dut)
    salidas = await ejecuta(dut, imgs, rng, 0.3)
    compara(salidas, imgs)


@cocotb.test()
async def extremos(dut):
    """Imagen negra, blanca y tablero: ReLU a cero y saturación a 255."""
    tab = np.array([[255 * ((y // 2 + x // 2) % 2) for x in range(28)] for y in range(28)])
    imgs = np.array([np.zeros((28, 28), int), np.full((28, 28), 255), tab])
    await arranca(dut)
    salidas = await ejecuta(dut, imgs)
    compara(salidas, imgs)


class Vista:
    """Señales de dentro de conv2 con nombre corto, para traza.py."""
    def __init__(self, dut):
        c2 = dut.u_c2
        self.clk = dut.clk
        self.p1_val, self.c2_val = dut.p1_val, dut.c2_val
        self.dentro, self.act, self.k, self.ig, self.og = c2.vd, c2.act, c2.k, c2.ig, c2.og
        self.grupo = c2.vc


@cocotb.test()
async def traza_plegado(dut):
    """Traza de la primera ventana completa de conv2: 32 pasos y su salida."""
    x, _ = mnist()
    await arranca(dut)
    guarda = os.environ.get("BANCO_SIM") == "icarus"
    t = Traza(Vista(dut), ["p1_val", "dentro", "act", "k", "ig", "og", "grupo", "c2_val"],
              "55a-plegado") if guarda else None
    envio = cocotb.start_soon(manda(dut, x[:1]))
    n = 0
    while n < 13 * 2 + 2:            # la ventana completa llega con el píxel (2, 2) del máximo 1
        await RisingEdge(dut.clk)
        await ReadOnly()
        n += int(dut.p1_val.value)
    if t:
        await t.captura(100)
        t.guarda()
    await envio
