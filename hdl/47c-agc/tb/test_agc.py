"""Banco cocotb de 47c-agc: cada muestra contra el modelo y la media de |y| en el objetivo tras cada salto."""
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
    await FallingEdge(dut.clk)
    dut.rst.value = 1
    dut.ent.value = 0
    for _ in range(3):
        await FallingEdge(dut.clk)
    dut.rst.value = 0
    a = modelo.Agc()
    errores, sal = 0, []
    for v in x:
        dut.ent.value = v
        await RisingEdge(dut.clk)
        await ReadOnly()
        ref = a.paso(v)
        hw = (dut.sal.value.to_signed(), dut.gan.value.to_unsigned())
        errores += hw != ref
        sal.append(hw[0])
        if traza:
            traza.muestra()
        await FallingEdge(dut.clk)
    assert errores == 0, f"{errores} muestras distintas del modelo"
    return sal


def en_objetivo(sal, n, tramos):
    """Física: al final de cada tramo la media de |y| está a menos del 8 % de REF."""
    largo = n // tramos
    for k in range(1, tramos + 1):
        m = sum(abs(v) for v in sal[k * largo - 400:k * largo]) / 400
        assert abs(m - modelo.REF) < 0.08 * modelo.REF, f"tramo {k}: media de |y| {m:.0f}"


@cocotb.test()
async def saltos_de_nivel(dut):
    """Tono con saltos de 100 a 1000 y a 30 LSB: tres decenas de decibelios."""
    reloj(dut)
    en_objetivo(await compara(dut, modelo.senal(9000, [100, 1000, 30])), 9000, 3)


@cocotb.test()
async def saturacion(dut):
    """Entrada a fondo de escala: y satura al principio y la ganancia baja sin desbordar."""
    reloj(dut)
    en_objetivo(await compara(dut, modelo.senal(3000, [2047], f=0.031)), 3000, 1)


@cocotb.test()
async def aleatoria(dut):
    """Cuatro tramos de nivel al azar (semilla 42) con ruido uniforme."""
    reloj(dut)
    rng = random.Random(42)
    niveles = [rng.randrange(40, 1500) for _ in range(4)]
    x = modelo.senal(12000, niveles, f=rng.uniform(0.005, 0.05))
    x = [max(-2047, min(2047, v + rng.randrange(-20, 21))) for v in x]
    en_objetivo(await compara(dut, x), 12000, 4)


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset y primeras muestras."""
    reloj(dut)
    t = Traza(dut, ["rst", "ent:s", "sal:s", "gan"], "47c-agc-arranque")
    await compara(dut, modelo.senal(300, [1000], f=0.05), traza=t)
    t.guarda()
