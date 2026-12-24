"""Banco cocotb de 40a-complementario: bit a bit con modelo.Complementario, y la física del sesgo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

import importlib.util

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

# el balanceo del banco de 40b-kalman, para comparar los dos filtros con los mismos datos
_spec = importlib.util.spec_from_file_location(
    "modelo_40b", Path(__file__).resolve().parents[2] / "40b-kalman" / "modelo.py")
_m35b = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_m35b)
estimulo = _m35b.estimulo


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value = 0
    dut.w.value = dut.b0.value = dut.z.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def compara(dut, datos, b0=0, rng=None):
    m = modelo.Complementario()
    dut.b0.value = b0
    errores, salidas = 0, []
    for w, z in datos:
        dut.w.value, dut.z.value, dut.val_ent.value = w, z, 1
        await RisingEdge(dut.clk)
        dut.val_ent.value = 0
        await ReadOnly()
        assert dut.val_sal.value == 1
        hw, ref = dut.theta.value.to_signed(), m.paso(w, z, b0)
        errores += hw != ref
        salidas.append(hw)
        await RisingEdge(dut.clk)
        for _ in range(rng.randrange(3) if rng else 0):
            await RisingEdge(dut.clk)
    assert errores == 0, f"{errores} de {len(datos)} muestras distintas del modelo"
    return salidas


@cocotb.test()
async def balanceo(dut):
    """El balanceo de 40b con 300 LSB de sesgo: sin calibrar el error medio es b·τ; calibrado, casi nulo."""
    await arranca(dut)
    datos, verdad = estimulo(3000, verdad=True)
    tau = 2 ** modelo.K - 1                       # muestras
    sal = await compara(dut, datos, b0=0)
    err = sum(s - v for s, v in zip(sal[1500:], verdad[1500:])) / 1500
    assert abs(err - 300 * tau) < 0.1 * 300 * tau, f"error medio {err:.0f} pasos, b·τ = {300 * tau}"
    await arranca(dut, reloj=False)
    sal = await compara(dut, datos, b0=300)
    err = sum(s - v for s, v in zip(sal[1500:], verdad[1500:])) / 1500
    assert abs(err) < 0.05 * 300 * tau, f"con b0 calibrado el error medio es {err:.0f} pasos"


@cocotb.test()
async def aleatoria(dut):
    """3000 muestras al azar (semilla 35), con saltos de z, w en todo el rango y huecos."""
    await arranca(dut)
    rng = random.Random(35)
    datos = [(rng.randrange(-32768, 32768), rng.randrange(-(1 << 31), 1 << 31)) if rng.random() < 0.05
             else (rng.randrange(-500, 500), rng.randrange(-(1 << 20), 1 << 20)) for _ in range(3000)]
    await compara(dut, datos, b0=rng.randrange(-2000, 2000), rng=rng)


@cocotb.test()
async def escalon(dut):
    """Traza: un escalón de z con el giróscopo quieto; θ sube con la constante de tiempo 2^K − 1."""
    t = Traza(dut, ["rst", "val_ent", "z:s", "theta:s", "val_sal"], "40a-complementario-escalon")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(40))
    await arranca(dut, reloj=False)
    await compara(dut, [(0, 1 << 20)] * 12, rng=random.Random(1))
    await captura
    t.guarda()
