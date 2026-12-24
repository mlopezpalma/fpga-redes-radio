"""Utilidades del banco de la FFT: genera tramas, las mete con huecos y compara cada bin con el modelo."""
import random

import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo


def tramas_aleatorias(N, n, semilla, amplitud=32767, circulo=True):
    """n tramas de N muestras complejas; con circulo, |x| ≤ amplitud (sin saturación interna)."""
    rng = np.random.default_rng(semilla)
    out = []
    for _ in range(n):
        if circulo:
            r = amplitud * np.sqrt(rng.random(N))
            a = 2 * np.pi * rng.random(N)
            xr, xi = np.floor(r * np.cos(a)).astype(np.int64), np.floor(r * np.sin(a)).astype(np.int64)
        else:
            xr = rng.integers(-32768, 32768, N)
            xi = rng.integers(-32768, 32768, N)
        out.append((xr, xi))
    return out


def tono(N, k, amplitud):
    n = np.arange(N)
    return (np.round(amplitud * np.cos(2 * np.pi * k * n / N)).astype(np.int64),
            np.round(amplitud * np.sin(2 * np.pi * k * n / N)).astype(np.int64))


async def reinicia(dut):
    cocotb_clock = Clock(dut.clk, 10, unit="ns")
    import cocotb
    cocotb.start_soon(cocotb_clock.start())
    dut.ent_val.value = 0
    dut.ent_re.value = 0
    dut.ent_im.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def ejecuta(dut, tramas, N, huecos=0.0, semilla=23, inversa=False, traza=None, ciclos_traza=0):
    """Mete las tramas (y tramas de ceros para vaciar el cauce) y compara bit a bit con el modelo.
    Devuelve el número de flancos válidos de entrada antes de la primera salida."""
    import cocotb
    await reinicia(dut)
    vaciado = -(-modelo.latencia(N) // N) + 1
    muestras = [(int(a), int(b)) for xr, xi in tramas for a, b in zip(xr, xi)] + [(0, 0)] * (vaciado * N)
    salidas, primera = [], []
    flancos = [0]

    async def monitor():
        while True:
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.sal_val.value == 1:
                if not primera:
                    primera.append(flancos[0])
                salidas.append((int(dut.sal_k.value), int(dut.sal_ini.value),
                                dut.sal_re.value.to_signed(), dut.sal_im.value.to_signed()))

    if traza is not None:
        cocotb.start_soon(traza.captura(ciclos_traza))
    cocotb.start_soon(monitor())
    rng = random.Random(semilla)
    for a, b in muestras:
        while huecos and rng.random() < huecos:
            dut.ent_val.value = 0
            await RisingEdge(dut.clk)
        dut.ent_val.value = 1
        dut.ent_re.value = a
        dut.ent_im.value = b
        await RisingEdge(dut.clk)
        flancos[0] += 1
    dut.ent_val.value = 0
    for _ in range(4):
        await RisingEdge(dut.clk)

    errores = 0
    for f, (xr, xi) in enumerate(tramas):
        ref_r, ref_i = modelo.fft(xr, xi, N=N, inversa=inversa)
        for k in range(N):
            kk, ini, r, i = salidas[f * N + k]
            errores += (kk != k) + (ini != (k == 0)) + (r != ref_r[k]) + (i != ref_i[k])
    assert errores == 0, f"{errores} discrepancias con el modelo"
    return primera[0] - 1   # índice del flanco válido que cargó la primera salida
