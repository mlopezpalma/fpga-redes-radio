"""Banco del ejercicio 9 (I2S con ranuras de S bits): compara sd_out y lrck, periodo a periodo, y las muestras recibidas con el modelo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def corre(dut, muestras, bits_rx=None, lazo=False, reloj=True):
    """Envía muestras [(izq, der)], una trama cada una; sd_in = bits_rx[periodo], o sd_out si lazo.
    Devuelve (periodos [(lrck, sd_out)], recibidas [(izq, der)], ciclos entre subidas de bclk)."""
    w = len(dut.izq)
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.sd_in.value = 0
    dut.izq.value, dut.der.value = muestras[0]
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    k, per, previo = 0, -1, 0
    periodos, recibidas, subidas = [], [], []
    ciclo = 0
    total = len(muestras) * 2 * int(dut.S.value)
    while per < total:
        await RisingEdge(dut.clk)
        await ReadOnly()
        ciclo += 1
        bclk, pide = int(dut.bclk.value), int(dut.pide.value)
        if int(dut.val_rx.value):
            recibidas.append((dut.izq_rx.value.to_signed(), dut.der_rx.value.to_signed()))
        if bclk and not previo and per >= 0:          # subida: el dato del periodo ya está quieto
            periodos.append((int(dut.lrck.value), int(dut.sd_out.value)))
            subidas.append(ciclo)
        bajada = previo and not bclk
        sd_out = int(dut.sd_out.value)
        previo = bclk
        await FallingEdge(dut.clk)
        if pide:
            k += 1
            if k < len(muestras):
                dut.izq.value, dut.der.value = muestras[k]
        if bajada:
            per += 1
            if bits_rx is not None and per < len(bits_rx):
                dut.sd_in.value = bits_rx[per]
        if lazo:
            dut.sd_in.value = sd_out
    assert w == len(dut.izq_rx)
    return periodos, recibidas, [b - a for a, b in zip(subidas, subidas[1:])]


def comprueba_tx(periodos, muestras, w, s):
    ref = modelo.serie(muestras, w, s)
    n = min(len(ref), len(periodos))
    malos = sum(a != b for a, b in zip(periodos[:n], ref[:n]))
    assert n >= len(ref) - 1 and malos == 0, f"{malos} periodos de {n} distintos del modelo"


@cocotb.test()
async def tx_dirigida(dut):
    """Extremos y signos: fondo de escala, −1, 0 y alternancias."""
    w = len(dut.izq)
    tope = (1 << (w - 1)) - 1
    m = [(tope, -tope - 1), (-1, 0), (0, -1), (0x5555 & tope, -0x2AAA), (1, -2)]
    per, _, dif = await corre(dut, m)
    comprueba_tx(per, m, w, int(dut.S.value))
    assert set(dif) == {2 * int(dut.DIV.value)}, f"periodo de bclk {set(dif)}"


@cocotb.test()
async def rx_aleatoria(dut):
    """El receptor con 12 tramas aleatorias (semilla 25) que el banco pone en sd_in como lo haría un micrófono."""
    w = len(dut.izq)
    rng = random.Random(25)
    m = [(rng.randrange(-(1 << (w - 1)), 1 << (w - 1)), rng.randrange(-(1 << (w - 1)), 1 << (w - 1)))
         for _ in range(12)]
    bits = [b for _, b in modelo.serie(m, w, int(dut.S.value))] + [m[-1][1] & 1]
    _, rec, _ = await corre(dut, [(0, 0)] * 13, bits_rx=bits)
    ref = modelo.recibe(bits, w, int(dut.S.value))
    assert rec[:len(ref)] == ref[:len(rec)] and len(rec) >= 11, f"recibidas {rec[:3]} frente a {ref[:3]}"


@cocotb.test()
async def lazo_aleatorio(dut):
    """sd_out unido a sd_in: lo que sale vuelve igual, una trama después (semilla 25)."""
    w = len(dut.izq)
    rng = random.Random(250)
    m = [(rng.randrange(-(1 << (w - 1)), 1 << (w - 1)), rng.randrange(-(1 << (w - 1)), 1 << (w - 1)))
         for _ in range(10)]
    per, rec, _ = await corre(dut, m, lazo=True)
    comprueba_tx(per, m, w, int(dut.S.value))
    assert rec[:len(m) - 1] == m[:len(m) - 1], f"{rec[:2]} frente a {m[:2]}"


@cocotb.test()
async def arranque(dut):
    """Traza para el diagrama de tiempos: el cambio de lrck y el MSB un periodo después."""
    t = Traza(dut, ["rst", "bclk", "lrck", "sd_out", "pide"], "30-e9-i2s-ranura")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(700))
    await corre(dut, [(0x4001, -0x4000), (0, 0)], reloj=False)
    await captura
    t.guarda()
