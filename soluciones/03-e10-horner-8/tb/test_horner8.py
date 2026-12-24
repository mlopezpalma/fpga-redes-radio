"""Banco cocotb de horner: compara cada salida válida con modelo.horner(), bit a bit.

Banco del ejercicio 10 (horner8, 8 segmentos): el de 03a, que lee ETAPAS del diseño.
"""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))                 # modelo.py
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
import modelo  # noqa: E402
from traza import Traza  # noqa: E402


def etapas(dut):
    try:
        return int(dut.ETAPAS.value)
    except (AttributeError, TypeError, ValueError):   # GHDL no publica los genéricos
        return modelo.ETAPAS_DEF


async def inicia(dut, c, reloj=True):
    if reloj:                                      # un solo reloj por prueba
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for nombre, v in zip(("c0", "c1", "c2", "c3", "c4"), c):
        getattr(dut, nombre).value = v
    dut.x.value = 0
    dut.val_ent.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, n, salidas):
    """Guarda y cada vez que val_sal está alto, hasta n salidas."""
    while len(salidas) < n:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            salidas.append(dut.y.value.to_signed())


async def flujo(dut, c, xs, hueco=0.0, rng=None, reloj=True):
    """Manda xs (con huecos al azar si hueco > 0) y compara con el modelo."""
    await inicia(dut, c, reloj)
    salidas = []
    tarea = cocotb.start_soon(recoge(dut, len(xs), salidas))
    k = 0
    while k < len(xs):
        hay = not (rng and rng.random() < hueco)
        dut.val_ent.value = int(hay)
        dut.x.value = xs[k] if hay else 0
        k += hay
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    await RisingEdge(dut.clk)   # sale de la fase de solo lectura
    ref = [modelo.horner(x, c) for x in xs]
    malas = sum(a != b for a, b in zip(salidas, ref))
    assert malas == 0, f"{malas} de {len(xs)} salidas distintas del modelo"


@cocotb.test()
async def coseno(dut):
    """y ≈ cos(πx/2)/2 con su polinomio de Taylor de grado 4: modelo bit a bit y física a 2⁻⁵."""
    a = math.pi / 2
    c = [modelo.a_q(v) for v in (0.5, 0, -a * a / 4, 0, a ** 4 / 48)]
    xs = [modelo.a_q(-1 + 2 * k / 400) for k in range(400)]
    await flujo(dut, c, xs)
    for x in xs:
        xr = x / 2 ** modelo.F
        assert abs(modelo.horner(x, c) / 2 ** modelo.F - math.cos(a * xr) / 2) < 2 ** -5


@cocotb.test()
async def extremos(dut):
    """Valores extremos: −1, casi 1 y cero, con coeficientes extremos (desbordan y envuelven)."""
    m, M = -(1 << 15), (1 << 15) - 1
    xs = [m, M, 0, -1, 1, m, m, M, M] * 4
    for k, c in enumerate(([M] * 5, [m] * 5, [M, m, M, m, M], [0, 0, 0, 0, M])):
        await flujo(dut, c, xs, reloj=(k == 0))


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 3) con un 30 % de ciclos sin dato, en cinco juegos de coeficientes."""
    rng = random.Random(3)
    for k in range(5):
        c = [rng.randrange(-(1 << 15), 1 << 15) for _ in range(5)]
        xs = [rng.randrange(-(1 << 15), 1 << 15) for _ in range(600)]
        await flujo(dut, c, xs, hueco=0.3, rng=rng, reloj=(k == 0))


@cocotb.test()
async def latencia(dut):
    """Mide los ciclos de val_ent a val_sal y deja la traza del diagrama de tiempos."""
    e = etapas(dut)
    t = Traza(dut, ["rst", "val_ent", "x:s", "val_sal", "y:s"], f"03-e10-horner-e{e}")
    c = [modelo.a_q(v) for v in (0.5, 0, -0.6, 0, 0.25)]
    await inicia(dut, c)
    captura = cocotb.start_soon(t.captura(24))
    for k in range(10):
        dut.val_ent.value = 1 if k in (2, 3, 4, 7) else 0
        dut.x.value = modelo.a_q(0.1 * k) if k in (2, 3, 4, 7) else 0
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await captura
    t.guarda()
    ve, vs = t.datos["val_ent"], t.datos["val_sal"]
    # la muestra se aplica antes del flanco que la registra: la traza la ve un ciclo antes de entrar
    lat = vs.index(1) - ve.index(1)
    assert lat == modelo.latencia(e), f"latencia {lat}, se esperaba {modelo.latencia(e)}"
