"""Banco de 25b: el propio banco hace de AD9226 (dato nuevo tOD después de cada flanco de subida de adc_clk)."""
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge, ReadOnly, Timer

import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402,F401

TOD_NS = 3   # retardo de salida del ADC simulado (la hoja da de 3,5 a 7 ns; aquí basta con que no sea cero)


async def adc_simulado(dut, palabras, otrs):
    for d, o in zip(palabras, otrs):
        await RisingEdge(dut.adc_clk)
        await Timer(TOD_NS, unit="ns")
        dut.d_adc.value = int(d)
        dut.otr.value = int(o)
    await RisingEdge(dut.adc_clk)   # se acaba la lista: el ADC deja de marcar recorte
    await Timer(TOD_NS, unit="ns")
    dut.otr.value = 0


async def recoge(dut, n_muestras, k):
    """Lee muestra con val y suma con val_suma; comprueba que val llega cada DIV ciclos."""
    muestras, sumas, ciclos = [], [], []
    c = 0
    while len(muestras) < n_muestras:
        await RisingEdge(dut.clk)
        await ReadOnly()
        c += 1
        if int(dut.val.value):
            muestras.append(dut.muestra.value.to_signed())
            ciclos.append(c)
        if int(dut.val_suma.value):
            sumas.append(dut.suma.value.to_signed())
    for _ in range(4):   # la última suma sale dos ciclos después de su última muestra
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.val_suma.value):
            sumas.append(dut.suma.value.to_signed())
    await FallingEdge(dut.clk)
    return muestras, sumas, ciclos


async def prueba(dut, palabras, otrs, W, K, DIV):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.d_adc.value = 0
    dut.otr.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    cocotb.start_soon(adc_simulado(dut, palabras, otrs))
    m, s, ciclos = await recoge(dut, len(palabras), K)
    rm, rs, rr = modelo.adc(palabras, otrs, W, K)
    assert m == rm, f"{sum(a != b for a, b in zip(m, rm))} muestras distintas del modelo"
    assert s == rs, "sumas distintas del modelo"
    assert int(dut.recortes.value) == rr, f"recortes {int(dut.recortes.value)} frente a {rr}"
    pasos = set(b - a for a, b in zip(ciclos, ciclos[1:]))
    assert pasos == {DIV}, f"val no llega cada {DIV} ciclos: {pasos}"
