"""Banco del producto en coma fija: el mismo para Verilog (Icarus) y VHDL con fixed_pkg (GHDL)."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

W, F = 16, 15
UNO = 1 << F            # 1,0 en Q1.15 no cabe: el mayor es UNO - 1
MIN, MAX = -(1 << (W - 1)), (1 << (W - 1)) - 1


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.a.value = 0
    dut.b.value = 0
    dut.rst.value = 1
    for _ in range(2):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def compara(dut, pares):
    """Mete un par por ciclo y compara cada salida, LATENCIA flancos después, con el modelo."""
    errores, d = [], modelo.LATENCIA - 1   # el par k entra en el flanco k y sale tras el k + d
    for k in range(len(pares) + d):
        if k < len(pares):
            dut.a.value, dut.b.value = pares[k]
        await RisingEdge(dut.clk)
        await ReadOnly()
        if k >= d:
            a, b = pares[k - d]
            ref = modelo.producto(a, b, W, F)
            y = dut.y.value.to_signed()
            if y != ref:
                errores.append((a, b, y, ref))
        await cocotb.triggers.Timer(1, unit="ns")   # sale de la fase de solo lectura
    assert not errores, f"{len(errores)} distintas del modelo, p. ej. {errores[:3]}"


@cocotb.test()
async def esquinas(dut):
    """Saturación (−1·−1) y los cuatro empates exactos, que van al par."""
    await arranca(dut)
    pares = [(MIN, MIN), (MIN, MAX), (MAX, MAX), (MIN, 1), (MAX, 1),
             (1, UNO >> 1), (3, UNO >> 1), (-1, UNO >> 1), (-3, UNO >> 1),
             (0, MIN), (MAX, -1)]
    await compara(dut, pares)
    # la física del redondeo, además del modelo: 0,5 LSB → 0; 1,5 → 2; −0,5 → 0; −1,5 → −2
    assert [modelo.producto(a, b) for a, b in pares[5:9]] == [0, 2, 0, -2]
    assert modelo.producto(MIN, MIN) == MAX


@cocotb.test()
async def aleatoria(dut):
    """3000 pares al azar (semilla 8), uno de cada diez en los extremos."""
    await arranca(dut)
    rng = random.Random(8)
    def valor():
        return rng.choice((MIN, MAX, -1, 0, 1)) if rng.random() < 0.1 else rng.randint(MIN, MAX)
    await compara(dut, [(valor(), valor()) for _ in range(3000)])


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: reset y latencia de 2 ciclos; cada par se mantiene dos ciclos."""
    t = Traza(dut, ["rst", "a:s", "b:s", "p:s", "y:s"], "08b-producto-q-arranque")
    captura = cocotb.start_soon(t.captura(16))
    await arranca(dut)
    pares = [(UNO >> 1, UNO >> 1), (MIN, MIN), (3, UNO >> 1), (-3, UNO >> 1), (MAX, -(UNO >> 2))]
    await compara(dut, [x for x in pares for _ in range(2)])
    await captura
    t.guarda()
