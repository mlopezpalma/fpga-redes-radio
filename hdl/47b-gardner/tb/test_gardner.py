"""Banco cocotb de 47b-gardner: compara cada ciclo con el modelo y comprueba que el ojo queda abierto."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


def reloj(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())


async def compara(dut, x, traza=None):
    """Reset de 6 ciclos con entrada 0 (llena la cadena sin reset) y una muestra por ciclo."""
    await FallingEdge(dut.clk)
    dut.rst.value = 1
    dut.ent.value = 0
    for _ in range(6):
        await FallingEdge(dut.clk)
    dut.rst.value = 0
    g = modelo.Gardner()
    errores, simbolos, pasos, primero = 0, [], [], None
    for n, v in enumerate(x):
        dut.ent.value = v
        await RisingEdge(dut.clk)
        await ReadOnly()
        ref = g.paso(v)
        hw = (dut.sal.value.to_signed(), int(dut.sal_val.value), dut.err.value.to_signed(),
              dut.paso.value.to_unsigned())
        if hw != ref:
            errores += 1
            primero = primero or (n, hw, ref)
        if hw[1]:
            simbolos.append(hw[0])
        pasos.append(hw[3])
        if traza:
            traza.muestra()
        await FallingEdge(dut.clk)
    assert errores == 0, f"{errores} ciclos distintos del modelo; el primero (ciclo, hw, modelo): {primero}"
    return simbolos, pasos


def ojo_abierto(simbolos, pasos, ppm, amp=800):
    """Física: tras enganchar, cada símbolo está lejos del umbral y w vale 1/(2(1 + ppm))."""
    ult = [abs(s) for s in simbolos[-500:]]
    assert min(ult) > 0.6 * amp, f"ojo cerrado: |y| mínimo {min(ult)}"
    w = sum(pasos[-2000:]) / 2000
    esperado = 2**15 / (1 + ppm * 1e-6)
    assert abs(w - esperado) < 2, f"paso medio {w:.1f} frente a {esperado:.1f}"


@cocotb.test()
async def enganche_300ppm(dut):
    reloj(dut)
    x, _, _ = modelo.senal(6000, ppm=300, tau=0.3)
    ojo_abierto(*await compara(dut, x), 300)


@cocotb.test()
async def reloj_lento_con_ruido(dut):
    reloj(dut)
    x, _, _ = modelo.senal(6000, ppm=-800, tau=0.8, ruido=40, semilla=2)
    ojo_abierto(*await compara(dut, x), -800)


@cocotb.test()
async def aleatoria(dut):
    """Tres casos al azar (semilla 42): desvío de ±1000 ppm, retardo y ruido."""
    reloj(dut)
    rng = random.Random(42)
    for _ in range(3):
        ppm = rng.uniform(-1000, 1000)
        x, _, _ = modelo.senal(5000, ppm=ppm, tau=rng.random(), ruido=rng.uniform(0, 50),
                               semilla=rng.randrange(1000))
        ojo_abierto(*await compara(dut, x), ppm)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: avisos de símbolo y paso del contador."""
    reloj(dut)
    t = Traza(dut, ["rst", "ent:s", "y:s", "sal:s", "sal_val", "err:s", "paso"], "47b-gardner-arranque")
    x, _, _ = modelo.senal(800, ppm=300, tau=0.3, semilla=9)
    await compara(dut, x, traza=t)
    t.guarda()
