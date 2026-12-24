"""Banco cocotb de 39b-svpwm: comparaciones y PWM, bit a bit contra modelo.py."""
import math
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "herramientas"))
from traza import Traza  # noqa: E402

W, B = modelo.W, modelo.B
M = 1 << B
MASCARA = (1 << W) - 1
VDC = 1 << (W - 1)


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val_ent.value = 0
    dut.valfa.value = dut.vbeta.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, muestras, huecos=0.0, rng=None):
    """Envía (valfa, vbeta) una por ciclo; recoge (ca, cb, cc)."""
    recibidas = []

    async def recoge():
        while len(recibidas) < len(muestras):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                recibidas.append((int(dut.ca.value), int(dut.cb.value),
                                  int(dut.cc.value)))

    tarea = cocotb.start_soon(recoge())
    for va, vb in muestras:
        while rng is not None and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.valfa.value = va & MASCARA
        dut.vbeta.value = vb & MASCARA
        dut.val_ent.value = 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    return recibidas


def compara(muestras, recibidas):
    esperadas = [modelo.comparaciones(*m) for m in muestras]
    malas = [(m, r, e) for m, r, e in zip(muestras, recibidas, esperadas)
             if r != e]
    assert not malas, f"{len(malas)} distintas; la primera: {malas[0]}"


def vector(mod, grados):
    """Vector de módulo mod·V_dc/√3 (mod = 1: límite lineal) y ángulo dado."""
    r = mod * VDC / math.sqrt(3)
    a = math.radians(grados)
    return round(r * math.cos(a)), round(r * math.sin(a))


@cocotb.test()
async def sectores(dut):
    """Los seis sectores y sus bordes, hasta el límite lineal: igual que el
    modelo, y a menos de 1 LSB de la SVPWM por sectores y tiempos."""
    await arranca(dut)
    muestras = [vector(m, g) for m in (0, 0.3, 0.7, 0.999)
                for g in range(0, 360, 5)]
    recibidas = await flujo(dut, muestras)
    compara(muestras, recibidas)
    for (va, vb), c in zip(muestras, recibidas):
        d = modelo.sectores(va, vb)[4]
        assert all(abs(ci - M * di) <= 1 for ci, di in zip(c, d)), (va, vb)


@cocotb.test()
async def aleatoria(dut):
    """Vectores al azar en todo el rango (semilla 34, 20 % de huecos):
    la sobremodulación satura a 0 y a 2^B igual que el modelo."""
    await arranca(dut)
    rng = random.Random(34)
    muestras = [(rng.randrange(-VDC, VDC), rng.randrange(-VDC, VDC))
                for _ in range(3000)]
    compara(muestras, await flujo(dut, muestras, huecos=0.2, rng=rng))


@cocotb.test()
async def pwm_centrado(dut):
    """Tres periodos completos: cada ciclo de pwm_a, b y c igual que el
    modelo, ciclo de trabajo c/2^B y pico en el centro. Deja la traza."""
    await arranca(dut)
    t = Traza(dut, ["portadora", "pwm_a", "pwm_b", "pwm_c", "pico"],
              "39b-svpwm-periodo")
    va, vb = vector(0.8, 20)
    await flujo(dut, [(va, vb)])
    esperado = modelo.comparaciones(va, vb)
    # espera al principio de un periodo: portadora a 0 subiendo
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.pico.value) == 1:
            break
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.portadora.value) == 0:
            await RisingEdge(dut.clk)     # segundo 0: el periodo empieza
            break
    await t.captura(3 * 2 * M)
    t.guarda()
    p = t.datos["portadora"]
    assert p[2 * M - 1] == 0 and p[2 * M] == 1, "periodo desalineado"
    for nombre, c in zip(("pwm_a", "pwm_b", "pwm_c"), esperado):
        # la salida es registrada: la muestra k es la comparación de la
        # portadora en k − 1; la primera muestra corresponde a la de 0
        obs = t.datos[nombre][:2 * M]
        assert obs == modelo.periodo(c), nombre
        assert all(t.datos[nombre][k] == (p[k - 1] < c)
                   for k in range(1, 3 * 2 * M)), nombre
        assert sum(obs) == 2 * c, nombre      # ciclo de trabajo c/2^B
    picos = [k for k, v in enumerate(t.datos["pico"]) if v]
    assert all(b - a == 2 * M for a, b in zip(picos, picos[1:])), picos
