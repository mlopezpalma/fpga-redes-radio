"""Banco cocotb de 58a-mac-doble: compara y1, y2, acc1 y acc2 con el modelo, bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, desp, relu):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val.value = dut.primero.value = dut.ultimo.value = 0
    dut.a.value = dut.w1.value = dut.w2.value = 0
    dut.desp.value, dut.relu.value = desp, relu
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, salidas, ciclos):
    for _ in range(ciclos):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            salidas.append((dut.y1.value.to_signed(), dut.y2.value.to_signed(),
                            dut.acc1.value.to_signed(), dut.acc2.value.to_signed()))


async def manda(dut, escalares, rng=None, hueco=0.0):
    """escalares: lista de (as, w1s, w2s). Un trío por ciclo; huecos al azar."""
    for as_, w1s, w2s in escalares:
        for k, tr in enumerate(zip(as_, w1s, w2s)):
            while rng is not None and rng.random() < hueco:
                dut.val.value = 0
                await RisingEdge(dut.clk)
            dut.val.value = 1
            dut.primero.value = int(k == 0)
            dut.ultimo.value = int(k == len(as_) - 1)
            dut.a.value, dut.w1.value, dut.w2.value = tr
            await RisingEdge(dut.clk)
    dut.val.value = dut.primero.value = dut.ultimo.value = 0


async def compara(dut, escalares, desp, relu, rng=None, hueco=0.0):
    ciclos = sum(len(e[0]) for e in escalares) * (3 if hueco else 1) + 20
    salidas = []
    mon = cocotb.start_soon(recoge(dut, salidas, ciclos))
    await manda(dut, escalares, rng, hueco)
    await mon
    ref = [modelo.mac_doble(*e, desp, relu) for e in escalares]
    assert salidas == ref, f"hardware {salidas[:4]}… frente a modelo {ref[:4]}…"
    for (as_, w1s, w2s), (_, _, s1, s2) in zip(escalares, salidas):   # y frente al exacto
        assert s1 == sum(x * w for x, w in zip(as_, w1s))
        assert s2 == sum(x * w for x, w in zip(as_, w2s))
    await RisingEdge(dut.clk)
    return salidas


@cocotb.test()
async def dirigida(dut):
    """Tres productos escalares a mano y la traza del diagrama de tiempos."""
    await arranca(dut, 2, 1)
    t = Traza(dut, ["val", "primero", "ultimo", "a:s", "w1:s", "w2:s", "c", "sp:s",
                    "cg3", "t1:s", "t2:s", "val_sal", "y1:s", "y2:s"], "58a-mac-doble-flujo")
    cap = cocotb.start_soon(t.captura(30))
    for _ in range(2):
        await RisingEdge(dut.clk)
    escalares = [([3, -2, 5], [1, 2, 3], [-4, 0, 1]),          # 14 → 4; -7 → ReLU 0
                 ([10] * 9, [7] * 9, [-3] * 9),                  # dos grupos: 7 + 2
                 ([-128] * 4, [-128] * 4, [127] * 4)]            # saturan a 127 y 0
    s = await compara(dut, escalares, 2, 1)
    assert [x[:2] for x in s] == [(4, 0), (127, 0), (127, 0)], s
    await cap
    t.guarda()


@cocotb.test()
async def extremos(dut):
    """1024 productos a fondo de escala: grupos de 7 llenos y acumuladores al límite."""
    await arranca(dut, 0, 0)
    n = 1 << 10
    escalares = [([-128] * n, [-128] * n, [-128] * n),          # +2^24 en las dos
                 ([-128] * n, [127] * n, [-128] * n),            # -16256·1024 y +2^24
                 ([127] * n, [-128] * n, [127] * n),
                 ([-128] * 7, [-128] * 7, [-128] * 7),           # un grupo justo lleno
                 ([-128] * 8, [-128] * 8, [-128] * 8)]           # 7 + 1
    await compara(dut, escalares, 0, 0)


@cocotb.test()
async def requantizacion(dut):
    """Todos los desplazamientos de 0 a 31, con y sin ReLU, y medios exactos."""
    rng = random.Random(520)
    await arranca(dut, 0, 0)
    for d in range(32):
        for relu in (0, 1):
            dut.desp.value, dut.relu.value = d, relu
            await RisingEdge(dut.clk)
            esc = []
            for _ in range(4):
                n = rng.randrange(1, 40)
                esc.append(([rng.randrange(-128, 128) for _ in range(n)],
                            [rng.randrange(-128, 128) for _ in range(n)],
                            [rng.randrange(-128, 128) for _ in range(n)]))
            if d:   # un medio exacto: acc = ±2^(d-1)·impar
                esc.append(([1], [1], [-1]))
            await compara(dut, esc, d, relu)


@cocotb.test()
async def aleatoria(dut):
    """Productos escalares de 1 a 1024 tríos al azar (semilla 52), con huecos del 20 %."""
    rng = random.Random(52)
    await arranca(dut, 0, 0)
    for _ in range(4):
        d, relu = rng.randrange(0, 14), rng.randrange(2)
        dut.desp.value, dut.relu.value = d, relu
        await RisingEdge(dut.clk)
        esc = []
        for _ in range(10):
            n = rng.choice([1, 2, 6, 7, 8, 13, 14, 15]) if rng.random() < 0.5 \
                else rng.randrange(1, 1025)
            esc.append(([rng.randrange(-128, 128) for _ in range(n)],
                        [rng.randrange(-128, 128) for _ in range(n)],
                        [rng.randrange(-128, 128) for _ in range(n)]))
        await compara(dut, esc, d, relu, rng, 0.2)
