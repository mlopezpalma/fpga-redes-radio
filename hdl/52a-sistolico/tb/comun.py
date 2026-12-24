"""Conductor y monitor del banco de 52a-sistolico (lo usan test_sistolico y test_sistolico8)."""
import json
import os
import random
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge
import modelo

TRAZAS = Path(__file__).resolve().parents[3] / "evidencia" / "trazas"
W, ACC = 8, 24


def dimension(dut):
    return len(dut.a_col) // W


async def reinicia(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.ent_val.value = dut.ent_pri.value = dut.ent_ult.value = 0
    dut.a_col.value = dut.b_fila.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


def programa(productos, huecos=None):
    """Lista de entradas ciclo a ciclo: (val, pri, ult, columna de A, fila de B), y k = 0 de cada producto."""
    ciclos, inicios = [], []
    for q, (A, B) in enumerate(productos):
        K = A.shape[1]
        inicios.append(len(ciclos))
        for k in range(K):
            ciclos.append((1, int(k == 0), int(k == K - 1), A[:, k], B[k, :]))
        ciclos += [(0, 0, 0, None, None)] * (huecos[q] if huecos else 0)
    return ciclos, inicios


async def ejecuta(dut, productos, huecos=None, sobran=40):
    """Aplica los productos y devuelve [(ciclo de salida, C)], con los ciclos contados desde la 1.ª entrada."""
    N = dimension(dut)
    ciclos, inicios = programa(productos, huecos)
    salidas = []
    await RisingEdge(dut.clk)
    for t in range(len(ciclos) + sobran):
        await FallingEdge(dut.clk)   # las entradas del ciclo t se capturan en el flanco t + 1
        val, pri, ult, a, b = ciclos[t] if t < len(ciclos) else (0, 0, 0, None, None)
        dut.ent_val.value, dut.ent_pri.value, dut.ent_ult.value = val, pri, ult
        if a is not None:
            dut.a_col.value = modelo.empaqueta(a, W)
            dut.b_fila.value = modelo.empaqueta(b, W)
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.sal_val.value):
            c = modelo.desempaqueta(dut.c.value.to_unsigned(), N * N, ACC)
            salidas.append((t + 1, [c[N * i:N * i + N] for i in range(N)]))
    await RisingEdge(dut.clk)
    return inicios, salidas


def compara(productos, salidas):
    assert len(salidas) == len(productos), f"{len(salidas)} salidas para {len(productos)} productos"
    for q, ((A, B), (_, C)) in enumerate(zip(productos, salidas)):
        ref = modelo.producto(A, B).tolist()
        assert C == ref, f"producto {q}: {C} ≠ {ref}"


def aleatorias(rng, N, K, lo=-128, hi=127):
    import numpy as np
    A = np.array([[rng.randint(lo, hi) for _ in range(K)] for _ in range(N)], dtype=np.int64)
    B = np.array([[rng.randint(lo, hi) for _ in range(N)] for _ in range(K)], dtype=np.int64)
    return A, B


def guarda(nombre, datos):
    """Ciclos medidos, para calculos/cap52.py (solo con Icarus, como traza.py)."""
    if os.environ.get("BANCO_SIM", "icarus") != "icarus":
        return
    TRAZAS.mkdir(parents=True, exist_ok=True)
    (TRAZAS / f"{nombre}.json").write_text(json.dumps(datos) + "\n", encoding="utf-8")


async def latencias(dut, semilla, nombre):
    """Productos aislados de K = 1 … 40: latencia medida frente a modelo.latencia(N, K)."""
    N = dimension(dut)
    rng = random.Random(semilla)
    Ks = [1, 2, 3, 4, 6, 8, 12, 16, 24, 32, 40]
    medidas = []
    for K in Ks:
        prod = [aleatorias(rng, N, K)]
        inicios, sal = await ejecuta(dut, prod, sobran=modelo.latencia(N, K) + 4)
        compara(prod, sal)
        lat = sal[0][0] - inicios[0]
        assert lat == modelo.latencia(N, K), f"K = {K}: {lat} ciclos ≠ {modelo.latencia(N, K)}"
        medidas.append(lat)
    return Ks, medidas


async def flujo(dut, semilla, Q=24):
    """Q productos seguidos, sin huecos, con K al azar ≥ 2N − 1: ciclos totales frente a la fórmula."""
    N = dimension(dut)
    rng = random.Random(semilla)
    Ks = [rng.randint(2 * N - 1, 4 * N) for _ in range(Q)]
    prod = [aleatorias(rng, N, K) for K in Ks]
    inicios, sal = await ejecuta(dut, prod)
    compara(prod, sal)
    for q, (t, _) in enumerate(sal):
        assert t - inicios[q] == modelo.latencia(N, Ks[q]), f"producto {q}: latencia {t - inicios[q]}"
    total = sal[-1][0] - inicios[0]
    assert total == modelo.ciclos_flujo(N, Ks), f"{total} ciclos ≠ {modelo.ciclos_flujo(N, Ks)}"
    return Ks, total
