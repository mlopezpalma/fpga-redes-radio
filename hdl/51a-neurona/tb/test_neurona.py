"""Banco cocotb de 51a-neurona: compara cada salida y con el modelo, bit a bit."""
import json
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

AQUI = Path(__file__).resolve().parents[1]
WA = modelo.anchura_acumulador()


async def arranca(dut, m0, desp):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val.value = dut.primero.value = dut.ultimo.value = 0
    dut.x.value = dut.w.value = dut.sesgo.value = 0
    dut.m0.value, dut.desp.value = m0, desp
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, salidas, ciclos):
    for _ in range(ciclos):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            salidas.append(int(dut.y.value))


async def manda(dut, neuronas, rng=None, hueco=0.0):
    """neuronas: lista de (xs, ws, sesgo). Un par por ciclo; huecos al azar."""
    for xs, ws, b in neuronas:
        for k, (x, w) in enumerate(zip(xs, ws)):
            while rng is not None and rng.random() < hueco:
                dut.val.value = 0
                await RisingEdge(dut.clk)
            dut.val.value = 1
            dut.primero.value = int(k == 0)
            dut.ultimo.value = int(k == len(xs) - 1)
            dut.x.value, dut.w.value, dut.sesgo.value = x, w, b
            await RisingEdge(dut.clk)
    dut.val.value = dut.primero.value = dut.ultimo.value = 0


async def compara(dut, neuronas, m0, desp, rng=None, hueco=0.0):
    ciclos = sum(len(n[0]) for n in neuronas) * (3 if hueco else 1) + 3 * len(neuronas) + 20
    salidas = []
    mon = cocotb.start_soon(recoge(dut, salidas, ciclos))
    await manda(dut, neuronas, rng, hueco)
    await mon
    ref = [modelo.neurona(xs, ws, b, m0, desp)[0] for xs, ws, b in neuronas]
    assert salidas == ref, f"hardware {salidas[:8]}… frente a modelo {ref[:8]}…"
    await RisingEdge(dut.clk)
    return salidas


@cocotb.test()
async def dirigida(dut):
    """Una neurona de 4 entradas hecha a mano, y la traza del diagrama de tiempos."""
    m0, desp = 1 << 15, 18          # M = 2^-3: y = round(acc/8)
    await arranca(dut, m0, desp)
    t = Traza(dut, ["val", "primero", "ultimo", "x", "w:s", "acc:s", "val_sal", "y"],
              "51a-neurona-flujo")
    cap = cocotb.start_soon(t.captura(24))
    for _ in range(2):
        await RisingEdge(dut.clk)
    neuronas = [([10, 20, 30, 40], [1, -2, 3, 4], 6),       # acc = 6 + 220 = 226 → 28
                ([200, 0, 255, 7], [-5, 9, -1, 2], 100),    # acc negativo → ReLU: 0
                ([255, 255, 255, 255], [127, 127, 127, 127], 0)]   # satura a 255
    s = await compara(dut, neuronas, m0, desp)
    assert s == [28, 0, 255], s
    await cap
    t.guarda()


@cocotb.test()
async def extremos(dut):
    """256 entradas a fondo de escala y sesgos extremos: el acumulador no desborda."""
    m0, desp = (1 << 16) - 1, 40
    await arranca(dut, m0, desp)
    lim = (1 << (WA - 2)) - 1
    neuronas = [([255] * 256, [-128] * 256, -lim - 1),
                ([255] * 256, [127] * 256, lim),
                ([255] * 256, [127] * 256, -lim - 1),
                ([0] * 256, [-128] * 256, lim)]
    for xs, ws, b in neuronas:
        acc = modelo.neurona(xs, ws, b, m0, desp)[1]
        assert -(1 << (WA - 1)) <= acc < (1 << (WA - 1))
    await compara(dut, neuronas, m0, desp)


@cocotb.test()
async def aleatoria(dut):
    """Cuatro capas al azar (semilla 46), con huecos del 20 % entre pares."""
    rng = random.Random(46)
    for capa in range(4):
        m0, desp = rng.randrange(1 << 15, 1 << 16), rng.randrange(14, 30)
        if capa == 0:
            await arranca(dut, m0, desp)
        else:
            dut.m0.value, dut.desp.value = m0, desp
            await RisingEdge(dut.clk)
        neuronas = []
        for _ in range(12):
            n = rng.randrange(1, 257)
            neuronas.append(([rng.randrange(256) for _ in range(n)],
                             [rng.randrange(-128, 128) for _ in range(n)],
                             rng.randrange(-(1 << 20), 1 << 20)))
        await compara(dut, neuronas, m0, desp, rng, 0.2)


@cocotb.test()
async def capa_real(dut):
    """La capa oculta de la red de dígitos (entrena.py) con diez imágenes, sin huecos."""
    red = json.loads((AQUI / "red.json").read_text())
    q = red["q"]
    import numpy as np
    d = np.load(AQUI / "datos" / "digitos.npz")
    xs_img = np.round(d["X"][-10:].astype(float) / 16 * 255).astype(int)
    await arranca(dut, q["m0"], q["desp"])
    neuronas = [([int(v) for v in x], q["w1"][j], q["b1"][j])
                for x in xs_img for j in range(len(q["b1"]))]
    s = await compara(dut, neuronas, q["m0"], q["desp"])
    assert any(v > 0 for v in s) and any(v == 0 for v in s)
