"""Lo común a los dos bancos de 04a: arranque, flujo de muestras y comparación con el modelo."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

# formatos que se prueban; GHDL no recibe parámetros y se queda con el primero
FORMATOS = [modelo.DEFECTO, dict(WA=18, FA=12, WB=12, FB=11, WO=12, FO=6)]


def formato(dut):
    """Los anchos de los puertos dicen qué formato tiene el diseño simulado."""
    anchos = (len(dut.a), len(dut.b), len(dut.y))
    return next(f for f in FORMATOS if (f["WA"], f["WB"], f["WO"]) == anchos)


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    dut.val_ent.value = 0
    dut.a.value = dut.b.value = dut.modo.value = dut.sat.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def flujo(dut, muestras, rng=None, huecos=0.0):
    """Envía (a, b, modo, sat) uno por ciclo, con huecos al azar; compara cada salida con el modelo."""
    f = formato(dut)
    esperadas = [modelo.multiplica(*m, **f) for m in muestras]
    recibidas = []

    async def recoge():
        while len(recibidas) < len(muestras):
            await RisingEdge(dut.clk)
            await ReadOnly()
            if dut.val_sal.value == 1:
                recibidas.append((dut.y.value.to_signed(), bool(dut.desb.value)))

    tarea = cocotb.start_soon(recoge())
    for m in muestras:
        while rng is not None and rng.random() < huecos:
            dut.val_ent.value = 0
            await RisingEdge(dut.clk)
        dut.a.value, dut.b.value, dut.modo.value, dut.sat.value = m
        dut.val_ent.value = 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await tarea
    await RisingEdge(dut.clk)
    malas = [(m, r, e) for m, r, e in zip(muestras, recibidas, esperadas) if r != e]
    assert not malas, f"{len(malas)} salidas distintas del modelo; la primera: {malas[0]}"
    return recibidas


def aleatorias(f, rng, n):
    ma, mb = 1 << (f["WA"] - 1), 1 << (f["WB"] - 1)
    return [(rng.randrange(-ma, ma), rng.randrange(-mb, mb), rng.randrange(4), rng.randrange(2))
            for _ in range(n)]
