"""Banco cocotb del FIR generado por Vitis HLS: compara el flujo de salida bit a bit con modelo.fir()."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.x_valido.value = 0
    dut.x_dato.value = 0
    dut.y_listo.value = 0
    dut.rst.value = 1
    for _ in range(4):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, xs, rng=None, hueco=0.0, freno=0.0, max_ciclos=None):
    """Manda xs con huecos en x_valido (probabilidad hueco) y frena la salida con y_listo = 0 (freno).
    Las entradas cambian en el flanco de bajada; el apretón de manos se lee 1 ns después y vale en la subida."""
    rng = rng or random.Random(0)
    ys, i, ciclos, aceptadas = [], 0, 0, []
    max_ciclos = max_ciclos or 40 * len(xs) + 200
    while len(ys) < len(xs) and ciclos < max_ciclos:
        await FallingEdge(dut.clk)
        manda = i < len(xs) and rng.random() >= hueco
        dut.x_valido.value = int(manda)
        dut.x_dato.value = (xs[i] if manda else 0) & 0xFFFF
        dut.y_listo.value = int(rng.random() >= freno)
        await Timer(1, unit="ns")
        if manda and dut.x_listo.value:
            i += 1
            aceptadas.append(ciclos)
        if dut.y_valido.value and dut.y_listo.value:
            ys.append(dut.y_dato.value.to_signed())
        ciclos += 1
    await FallingEdge(dut.clk)
    dut.x_valido.value = 0
    return ys, aceptadas


def compara(ys, xs):
    ref = modelo.fir(xs)
    malas = [k for k, (a, b) in enumerate(zip(ys, ref)) if a != b]
    assert len(ys) == len(xs), f"salen {len(ys)} muestras de {len(xs)}"
    assert not malas, f"{len(malas)} muestras distintas del modelo; la primera, la {malas[0]}"


@cocotb.test()
async def impulso(dut):
    """Un impulso de valor 2^15 − 1 devuelve los coeficientes (redondeados)."""
    await arranca(dut)
    xs = [32767] + [0] * 20
    ys, _ = await flujo(dut, xs)
    compara(ys, xs)


@cocotb.test()
async def saturacion(dut):
    """Escalones de fondo de escala: la ganancia en continua es 1 y la salida satura sin dar la vuelta."""
    await arranca(dut)
    xs = [32767] * 40 + [-32768] * 40 + [32767, -32768] * 20
    ys, _ = await flujo(dut, xs)
    compara(ys, xs)


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 11) con un 20 % de huecos en la entrada y un 20 % de frenos en la salida."""
    await arranca(dut)
    rng = random.Random(11)
    xs = [rng.randrange(-32768, 32768) for _ in range(3000)]
    ys, _ = await flujo(dut, xs, rng, hueco=0.2, freno=0.2)
    compara(ys, xs)


@cocotb.test()
async def caudal(dut):
    """A plena carga entra una muestra cada II ciclos en régimen permanente; deja la traza del diagrama de tiempos."""
    t = Traza(dut, ["rst", "x_valido", "x_listo", "x_dato:s", "y_valido", "y_dato:s"], "11-e10-fir-mano-caudal")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(40))
    dut.x_valido.value = 0
    dut.x_dato.value = 0
    dut.y_listo.value = 1
    dut.rst.value = 1
    for _ in range(4):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    xs = [32767] + [0] * 7 + [16384] * 200
    ys, aceptadas = await flujo(dut, xs)
    compara(ys, xs)
    # régimen permanente: las primeras entran más deprisa mientras se llena el registro de entrada (regslice)
    pasos = [b - a for a, b in zip(aceptadas, aceptadas[1:])][8:]
    assert max(pasos) == min(pasos) == modelo.II, f"intervalo entre muestras {set(pasos)}, se esperaba {modelo.II}"
    await captura
    t.guarda()
