"""Banco de 49-e9: el bus del generador, ciclo a ciclo contra el de 49a, y en bucle por el modelo de 49a."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

import modelo


async def genera(dut, ms, modo2r):
    cocotb.start_soon(Clock(dut.clk, 4, unit="ns").start())
    dut.modo2r.value = modo2r
    dut.rst.value = 1
    k = 0
    for v, n in zip(ms[0], ("i0", "q0", "i1", "q1")):
        getattr(dut, n).value = v
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await Timer(1, unit="ns")
    sal = []
    for _ in range(len(ms) * (4 if modo2r else 2)):
        toma = int(dut.toma.value)       # «toma» antes del flanco: en él se copia la muestra
        await RisingEdge(dut.clk)
        await ReadOnly()
        sal.append((int(dut.d_r.value), int(dut.d_f.value), int(dut.fr_r.value), int(dut.fr_f.value)))
        await Timer(1, unit="ns")
        if toma:   # la fuente pasa a la muestra siguiente
            k += 1
            for v, n in zip(ms[min(k, len(ms) - 1)], ("i0", "q0", "i1", "q1")):
                getattr(dut, n).value = v
    return sal


async def prueba(dut, modo2r, semilla):
    ms = modelo.LVDS.muestras_al_azar(300, semilla)
    if not modo2r:
        ms = [(i, q, 0, 0) for i, q, _, _ in ms]
    sal = await genera(dut, ms, modo2r)
    ref = modelo.bus(ms, modo2r)
    assert sal == ref, "el bus no es el de 49a"
    # en bucle: el modelo de 49a devuelve las muestras (todas menos la primera trama de enganche)
    rec = [s for s in modelo.LVDS.simula(sal + [(0, 0, 0, 0)] * 3, modo2r) if s[4]]
    rec = [r[:4] if modo2r else r[:2] + (0, 0) for r in rec]
    assert rec == ms[len(ms) - len(rec):] and len(rec) >= len(ms) - 1


@cocotb.test()
async def r1(dut):
    await prueba(dut, 0, 9)


@cocotb.test()
async def r2(dut):
    await prueba(dut, 1, 99)


@cocotb.test()
async def aleatoria(dut):
    """Semilla 44: otro lote en 2R2T."""
    await prueba(dut, 1, 44)
