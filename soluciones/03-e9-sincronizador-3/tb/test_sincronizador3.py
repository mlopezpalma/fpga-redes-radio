"""Banco del ejercicio 9: el sincronizador de 03b con N = 3, contra modelo.simula() con n = 3, bit a bit.

Compara, flanco a flanco, ocupado_a en el dominio A y nivel_b, pulso_b, valido_b y dato_b en el B.
"""
import json
import random
import sys
from pathlib import Path

import cocotb
from cocotb.triggers import ReadOnly, RisingEdge, Timer
from cocotb.utils import get_sim_time

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import modelo  # noqa: E402

TRAZAS = Path(__file__).resolve().parents[3] / "evidencia" / "trazas"
INICIO = 5_000   # ps hasta el primer flanco de clk


async def reloj(senal, periodo, primero):
    """Reloj propio, en ps, para saber exactamente dónde cae cada flanco de subida."""
    senal.value = 0
    await Timer(primero, unit="ps")
    while True:
        senal.value = 1
        await Timer(periodo // 2, unit="ps")
        senal.value = 0
        await Timer(periodo - periodo // 2, unit="ps")


def lee(v):
    try:
        return v.to_unsigned()
    except ValueError:   # X antes del primer dato
        return None


async def ejecuta(dut, entradas, tb=modelo.TB, n_rst_b=3, traza=None):
    t0 = get_sim_time(unit="ps")
    cocotb.start_soon(reloj(dut.clk, modelo.TA, INICIO))
    cocotb.start_soon(reloj(dut.clk_b, tb, INICIO + modelo.DESFASE_B))
    sal_a, sal_b = [], []

    async def dominio_b():
        dut.rst_b.value = 1
        for j in range(10 ** 9):
            await RisingEdge(dut.clk_b)
            if j == n_rst_b - 1:
                dut.rst_b.value = 0

    async def mira_b():
        while True:
            await RisingEdge(dut.clk_b)
            await ReadOnly()
            sal_b.append((int(dut.nivel_b.value), int(dut.pulso_b.value), int(dut.valido_b.value),
                          lee(dut.dato_b.value), get_sim_time(unit="ps") - t0 - INICIO))

    async def mira_a():
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            sal_a.append(int(dut.ocupado_a.value))

    cocotb.start_soon(dominio_b())
    cocotb.start_soon(mira_b())
    cocotb.start_soon(mira_a())
    for rst, nivel, pulso, envia, dato in entradas:
        dut.rst.value, dut.nivel_a.value, dut.pulso_a.value = rst, nivel, pulso
        dut.envia_a.value, dut.dato_a.value = envia, dato
        await RisingEdge(dut.clk)
    await Timer(modelo.TA - 1, unit="ps")   # los flancos de B que caen antes del siguiente de A
    ref_a, ref_b = modelo.simula(entradas, [1] * n_rst_b, tb=tb)
    sal_b = sal_b[:len(ref_b)]
    assert len(sal_a) >= len(ref_a) and len(sal_b) == len(ref_b), (len(sal_a), len(sal_b), len(ref_b))
    assert [s[4] for s in sal_b] == [r[4] for r in ref_b], "los flancos de clk_b no caen donde dice el modelo"
    malas_a = sum(x != y for x, y in zip(sal_a[3:], ref_a[3:]))
    malas_b = sum((x[0], x[1], x[2]) != (y[0], y[1], y[2]) or (y[2] and x[3] != y[3])
                  for x, y in zip(sal_b[n_rst_b:], ref_b[n_rst_b:]))
    assert malas_a == 0 and malas_b == 0, f"{malas_a} salidas de A y {malas_b} de B distintas del modelo"
    if traza:
        TRAZAS.mkdir(parents=True, exist_ok=True)
        (TRAZAS / f"{traza}.json").write_text(json.dumps(
            {"ta_ps": modelo.TA, "tb_ps": tb, "desfase_b_ps": modelo.DESFASE_B,
             "entradas": entradas, "ocupado_a": sal_a[:len(ref_a)],
             "b": [list(s) for s in sal_b]}, ensure_ascii=False) + "\n", encoding="utf-8")
    return ref_a, ref_b


def con_reset(filas, n=3):
    return [(1, 0, 0, 0, 0)] * n + filas


@cocotb.test()
async def nivel(dut):
    """Un nivel que cambia cada 1 a 6 ciclos de A llega igual a B, con 2 o 3 flancos de B de retraso."""
    rng = random.Random(3)
    filas, v = [], 0
    while len(filas) < 600:
        filas += [(0, v, 0, 0, 0)] * rng.randint(1, 6)
        v ^= 1
    await ejecuta(dut, con_reset(filas))


@cocotb.test()
async def pulsos(dut):
    """Pulsos separados 3 ciclos de A o más: ninguno se pierde."""
    rng = random.Random(3)
    filas = []
    while len(filas) < 900:
        filas += [(0, 0, 1, 0, 0)] + [(0, 0, 0, 0, 0)] * rng.randint(2, 8)
    _, ref_b = await ejecuta(dut, con_reset(filas))
    assert sum(r[1] for r in ref_b) == sum(f[2] for f in filas)


@cocotb.test()
async def pulsos_cercanos(dut):
    """Pulsos en ciclos seguidos de A: el modelo y el diseño pierden los mismos."""
    rng = random.Random(3)
    filas = [(0, 0, int(rng.random() < 0.5), 0, 0) for _ in range(600)]
    _, ref_b = await ejecuta(dut, con_reset(filas))
    assert sum(r[1] for r in ref_b) < sum(f[2] for f in filas)


@cocotb.test()
async def datos(dut):
    """Envía 8 bits al azar en cada ciclo; el diseño acepta uno cuando no está ocupado."""
    rng = random.Random(3)
    filas = [(0, 0, 0, 1, rng.randrange(256)) for _ in range(1500)]
    await ejecuta(dut, con_reset(filas))


@cocotb.test()
async def aleatoria(dut):
    """Todas las entradas al azar (semilla 3), con clk_b de 7,3 ns, más rápido que clk."""
    rng = random.Random(3)
    filas = [(0, rng.randint(0, 1), int(rng.random() < 0.1), rng.randint(0, 1), rng.randrange(256))
             for _ in range(1500)]
    await ejecuta(dut, con_reset(filas))


@cocotb.test()
async def aleatoria_lento(dut):
    """Lo mismo con clk_b de 23,3 ns, más lento que clk: los pulsos deben ir separados 3 ciclos de B."""
    rng = random.Random(4)
    filas = []
    while len(filas) < 1500:
        filas += [(0, rng.randint(0, 1), 1, rng.randint(0, 1), rng.randrange(256))]
        filas += [(0, filas[-1][1], 0, 0, 0)] * rng.randint(8, 14)
    _, ref_b = await ejecuta(dut, con_reset(filas), tb=23_300)
    assert sum(r[1] for r in ref_b) == sum(f[2] for f in filas)


@cocotb.test()
async def latencia_n3(dut):
    """Con N = 3, pulso_b sale entre 2 y 3 periodos de clk_b tras el flanco de A."""
    filas = [(0, 0, 0, 0, 0)] * 5 + [(0, 0, 1, 0, 0)] + [(0, 0, 0, 0, 0)] * 10
    _, ref_b = await ejecuta(dut, con_reset(filas))
    t_pulso = next(r[4] for r in ref_b if r[1])
    retraso = (t_pulso - 8 * modelo.TA) / modelo.TB
    assert modelo.N - 1 < retraso <= modelo.N, retraso
