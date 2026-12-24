"""Banco cocotb del PRBS: generador y comprobador contra el modelo, y las propiedades de la secuencia."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

N, T, W = 7, 6, 10


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.gen_en.value = 0
    dut.inyecta.value = 0
    dut.chk_val.value = 0
    dut.chk.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def bucle(dut, n, inyecta=(), canal=None):
    """El generador alimenta al comprobador por un «cable» de un ciclo; canal(k, palabra) puede alterarla.
    Devuelve (palabras generadas, salidas del comprobador)."""
    gen, chk = [], []
    pendiente = None
    for k in range(n + 2):
        dut.gen_en.value = 1 if k < n else 0
        dut.inyecta.value = 1 if k in inyecta else 0
        if pendiente is not None:
            dut.chk_val.value, dut.chk.value = 1, pendiente
        else:
            dut.chk_val.value = 0
        await RisingEdge(dut.clk)
        await ReadOnly()
        if pendiente is not None:
            chk.append((dut.err_pal.value.to_unsigned(), dut.errores.value.to_unsigned()))
        if k < n:
            g = dut.gen.value.to_unsigned()
            gen.append(g)
            pendiente = canal(k, g) if canal else g
        else:
            pendiente = None
        await Timer(1, unit="ns")
    return gen, chk


@cocotb.test()
async def periodo_y_equilibrio(dut):
    """Dos periodos de PRBS7: coincide con el modelo, se repite cada 127 bits y tiene 64 unos y 63 ceros."""
    await arranca(dut)
    n = 2 * 127
    gen, chk = await bucle(dut, n)
    assert gen == modelo.genera(n, N, T, W)
    bits = "".join(f"{p:010b}" for p in gen)
    assert bits[:127] == bits[127:254]
    assert bits[:127].count("1") == 64
    assert chk == modelo.comprueba(gen, N, T, W)
    assert chk[-1][1] == 0 and all(e == 0 for e, _ in chk[1:])   # la 1.ª palabra llena el registro


@cocotb.test()
async def errores_inyectados(dut):
    """Cada bit invertido en el generador da tres errores en el comprobador (los términos del polinomio)."""
    await arranca(dut)
    iny = (20, 45, 46, 90)
    gen, chk = await bucle(dut, 120, inyecta=iny)
    assert gen == modelo.genera(120, N, T, W, inyecta=iny)
    assert chk == modelo.comprueba(gen, N, T, W)
    assert chk[-1][1] == 3 * len(iny)


@cocotb.test()
async def canal_ruidoso(dut):
    """Canal con BER de 10⁻³ (semilla 3100): el comprobador cuenta lo que dice el modelo."""
    await arranca(dut)
    rng = random.Random(3100)

    def canal(k, g):
        for i in range(W):
            if rng.random() < 1e-3:
                g ^= 1 << i
        return g

    gen, chk = await bucle(dut, 4000, canal=canal)
    # lo recibido se rehace con la misma semilla
    rng2 = random.Random(3100)
    rx = [g ^ sum(1 << i for i in range(W) if rng2.random() < 1e-3) for g in gen]
    assert chk == modelo.comprueba(rx, N, T, W)
    assert chk[-1][1] > 0


@cocotb.test()
async def traza(dut):
    """Traza del arranque y de un error inyectado: una palabra cada dos ciclos, del generador al comprobador."""
    t = Traza(dut, ["rst", "gen_en", "inyecta", "gen", "chk_val", "chk", "err_pal", "errores"], "36c-prbs")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(24))
    await arranca(dut, reloj=False)
    ant = None
    for k in range(10):
        dut.gen_en.value, dut.inyecta.value = 1, int(k == 5)
        if ant is not None:
            dut.chk_val.value, dut.chk.value = 1, ant
        await RisingEdge(dut.clk)
        dut.gen_en.value, dut.inyecta.value, dut.chk_val.value = 0, 0, 0
        await RisingEdge(dut.clk)
        ant = dut.gen.value.to_unsigned()   # gen no cambia en este flanco: gen_en estaba a 0
    await captura
    t.guarda()
