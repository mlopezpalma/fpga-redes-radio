"""Banco cocotb del PID: compara cada salida (u, sat) con el modelo bit a bit, en lazo abierto y
en lazo cerrado con el modelo físico del motor (planta.py)."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo
import planta

HERR = Path(__file__).resolve().parents[3] / "herramientas"
sys.path.insert(0, str(HERR))
from traza import Traza  # noqa: E402

g = modelo.ganancia


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    await FallingEdge(dut.clk)
    dut.rst.value, dut.en.value, dut.aw.value = 1, 0, 1
    dut.cons.value = dut.med.value = 0
    dut.kp.value = dut.ki.value = dut.kd.value = 0
    for _ in range(2):
        await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.rst.value = 0


async def muestra(dut, ref, med, kp, ki, kd, aw=1, hueco=0):
    """Un pulso de en y espera a val; devuelve (u, sat) del HDL."""
    dut.cons.value, dut.med.value = ref, med
    dut.kp.value, dut.ki.value, dut.kd.value, dut.aw.value = kp, ki, kd, aw
    dut.en.value = 1
    await RisingEdge(dut.clk)
    await FallingEdge(dut.clk)
    dut.en.value = 0
    for _ in range(modelo.LATENCIA):
        await RisingEdge(dut.clk)
    await ReadOnly()
    assert int(dut.val.value) == 1, "val no sube a la latencia esperada"
    r = (dut.u.value.to_signed(), int(dut.sat.value))
    await FallingEdge(dut.clk)
    for _ in range(hueco):
        await FallingEdge(dut.clk)
    return r


def guarda(nombre, datos):
    if os.environ.get("BANCO_SIM", "icarus") != "icarus":
        return
    d = Path(__file__).resolve().parents[3] / "evidencia" / "trazas"
    d.mkdir(parents=True, exist_ok=True)
    (d / f"{nombre}.json").write_text(json.dumps(datos, ensure_ascii=False) + "\n", encoding="utf-8")


async def lazo(dut, Kp, KiT, Kd, ref, n, aw=1, carga=1.0):
    """Cierra el lazo: medida del motor → PID en el HDL → tensión al motor. Compara con el modelo."""
    motor, m = planta.Motor(carga=carga), modelo.PID()
    kp, ki, kd = g(Kp), g(KiT), g(Kd)
    med, r = 0, {"ref": ref, "med": [], "u": [], "sat": []}
    for _ in range(n):
        hw = await muestra(dut, ref, med, kp, ki, kd, aw)
        assert hw == m.paso(ref, med, kp, ki, kd, aw), f"muestra {len(r['u'])}: HDL {hw}"
        r["med"].append(med)
        r["u"].append(hw[0])
        r["sat"].append(hw[1])
        med = motor.paso(hw[0])
    return r


@cocotb.test()
async def escalones(dut):
    """Pruebas dirigidas: P solo, I solo, D solo y saturación en los dos sentidos."""
    await arranca(dut)
    m = modelo.PID()
    casos = [(100, 0, g(1.5), 0, 0), (100, 40, g(1.5), 0, 0), (0, 0, 0, g(0.25), 0)] + \
            [(50, 20, 0, g(0.25), 0)] * 6 + [(0, k * 7, 0, 0, g(2.0)) for k in range(8)] + \
            [(30000, -30000, g(30), g(30), 0)] * 3 + [(-30000, 30000, g(30), g(30), 0)] * 3
    for c in casos:
        hw = await muestra(dut, *c)
        assert hw == m.paso(*c), f"{c}: HDL {hw}"


@cocotb.test()
async def aleatoria(dut):
    """Semilla 33: 1500 muestras con entradas, ganancias y separación entre muestras al azar."""
    await arranca(dut)
    rng = random.Random(33)
    m = modelo.PID()
    for k in range(1500):
        if k % 100 == 0:
            kp, ki, kd = (rng.randrange(-(1 << 17), 1 << 17) >> rng.randrange(0, 12) for _ in range(3))
            aw = rng.randrange(2)
        ref, med = rng.randrange(-32768, 32768) >> rng.randrange(0, 14), rng.randrange(-32768, 32768) >> 4
        hw = await muestra(dut, ref, med, kp, ki, kd, aw, hueco=rng.randrange(0, 3))
        assert hw == m.paso(ref, med, kp, ki, kd, aw), f"muestra {k}: HDL {hw}"


@cocotb.test()
async def lazo_cerrado(dut):
    """Tres pares de ganancias con el motor de planta.py; física: la media final es la referencia."""
    await arranca(dut)
    res = {}
    for Kp, KiT in ((1.0, 0.3), (2.0, 0.5), (8.0, 3.0)):
        await arranca(dut, reloj=False)
        r = await lazo(dut, Kp, KiT, 0.0, 200, 80)
        fin = r["med"][-20:]
        assert abs(sum(fin) / len(fin) - 200) <= 1, fin
        res[f"{Kp:g}-{KiT:g}"] = r
    guarda("38b-pid-lazo", res)


@cocotb.test()
async def antiwindup(dut):
    """Escalón que satura la salida, sin y con antiwindup; con él, el sobreimpulso es menor."""
    res = {}
    await arranca(dut)
    for aw in (0, 1):
        await arranca(dut, reloj=False)
        res[f"aw{aw}"] = await lazo(dut, 2.0, 0.5, 0.0, 450, 60, aw=aw)
    pico = {k: max(v["med"]) for k, v in res.items()}
    assert pico["aw1"] < pico["aw0"], pico
    guarda("38b-pid-antiwindup", res)


@cocotb.test()
async def ondas(dut):
    """Traza para el diagrama de tiempos: dos muestras y el multiplicador compartido."""
    t = Traza(dut, ["en", "fase", "prod:s", "acc:s", "u:s", "val"], "38b-pid-ondas")
    await arranca(dut)
    captura = cocotb.start_soon(t.captura(16))
    m = modelo.PID()
    for ref, med in ((300, 100), (300, 180)):
        hw = await muestra(dut, ref, med, g(1.5), g(0.25), g(0.5))
        assert hw == m.paso(ref, med, g(1.5), g(0.25), g(0.5))
    await captura
    t.guarda()
