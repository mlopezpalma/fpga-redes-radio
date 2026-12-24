"""Banco cocotb del decodificador de cuadratura: compara las seis salidas con el modelo en cada ciclo."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

N = 64                 # líneas del encoder de la prueba (pocas, para ver muchas vueltas)
SALIDAS = ("pos", "vel", "per", "sentido", "val", "err")


def lee(dut):
    r = {}
    for s in SALIDAS:
        v = getattr(dut, s).value
        r[s] = v.to_signed() if s in ("pos", "vel") else int(v)
    return r


async def corre(dut, angulos, cada, m, rst_ciclos=2, ab=None):
    """Recorre la lista de ángulos (uno por ciclo); muestra cada `cada` ciclos. Devuelve las salidas."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    sal = []
    for k, th in enumerate(angulos):
        a, b = ab[k] if ab else modelo.encoder(th, N)
        rst = int(k < rst_ciclos)
        mu = int(k % cada == cada - 1)
        await FallingEdge(dut.clk)
        dut.a.value, dut.b.value, dut.rst.value, dut.muestra.value = a, b, rst, mu
        await RisingEdge(dut.clk)
        ref = m.paso(a, b, mu, rst)
        await ReadOnly()
        hw = lee(dut)
        assert hw == ref, f"ciclo {k}: HDL {hw} y modelo {ref}"
        sal.append(hw)
    return sal


def perfil(ciclos, omegas):
    """Ángulo por ciclo con velocidad constante a tramos (rad por ciclo)."""
    th, r = 0.0, []
    tramo = ciclos // len(omegas)
    for k in range(ciclos):
        th += omegas[min(k // tramo, len(omegas) - 1)]
        r.append(th)
    return r


@cocotb.test()
async def velocidad_por_cuenta(dut):
    """Física: a velocidad constante, vel = 4N·Δθ/2π con error de un flanco como mucho."""
    w = 2 * math.pi / N / 37.3          # una línea cada 37,3 ciclos
    m = modelo.Cuadratura()
    sal = await corre(dut, perfil(6000, [w]), 500, m)
    ideal = 4 * N * w * 500 / (2 * math.pi)
    vels = [s["vel"] for s in sal[1000:] if s["val"]]
    assert vels and all(abs(v - ideal) <= 1 for v in vels), (vels, ideal)
    assert sal[-1]["err"] == 0


@cocotb.test()
async def velocidad_por_periodo(dut):
    """Física: per = ciclos por línea con error de un ciclo; al invertir el giro, pos baja."""
    w = 2 * math.pi / N / 151.6
    m = modelo.Cuadratura()
    sal = await corre(dut, perfil(8000, [w, -w]), 1000, m)
    pers = {s["per"] for s in sal[1500:3900]}
    assert pers <= {151, 152}, pers
    assert sal[-1]["pos"] < sal[3999]["pos"] and sal[-1]["sentido"] == 1


@cocotb.test()
async def paso_perdido(dut):
    """Si A y B cambian en el mismo ciclo, err se queda a 1."""
    m = modelo.Cuadratura()
    ab = [(0, 0)] * 20 + [(1, 0)] * 10 + [(0, 1)] * 10 + [(0, 1)] * 10
    sal = await corre(dut, [0.0] * len(ab), 7, m, ab=ab)
    assert sal[-1]["err"] == 1


@cocotb.test()
async def aleatoria(dut):
    """Semilla 33: velocidades al azar (también paradas y cambios de sentido), comparando cada ciclo."""
    rng = random.Random(33)
    omegas = [rng.choice([0.0, 1.0, -1.0]) * rng.uniform(0.0, 2 * math.pi / N / 12) for _ in range(10)]
    m = modelo.Cuadratura()
    await corre(dut, perfil(20000, omegas), 333, m)


@cocotb.test()
async def ondas(dut):
    """Traza para el diagrama de tiempos: giro hacia delante y vuelta atrás."""
    t = Traza(dut, ["a", "b", "pos:s", "sentido", "muestra", "vel:s"], "38a-cuadratura-ondas")
    w = 2 * math.pi / N / 12
    angs = perfil(96, [w, w, -w])
    m = modelo.Cuadratura()
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(96))
    await corre(dut, angs, 32, m)
    await captura
    t.guarda()
