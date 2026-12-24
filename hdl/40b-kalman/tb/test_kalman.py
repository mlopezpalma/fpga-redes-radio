"""Banco cocotb de 40b-kalman: cada salida, bit a bit con modelo.Kalman, y la física (sesgo y golpes)."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut, reloj=True):
    if reloj:
        cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value = 0
    dut.w.value = 0
    dut.z.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)


async def muestra(dut, w, z):
    """Entrega (w, z) un ciclo y espera val_sal; devuelve (θ, sesgo, anomalía, K0) y los ciclos."""
    dut.w.value = w
    dut.z.value = z
    dut.val_ent.value = 1
    await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    for ciclos in range(1, modelo.LATENCIA_MAX + 1):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            r = (dut.theta.value.to_signed(), dut.sesgo.value.to_signed(), int(dut.anom.value),
                 dut.k0.value.to_unsigned())
            await RisingEdge(dut.clk)
            return r, ciclos
    raise AssertionError("val_sal no llega")


async def compara(dut, datos, rng=None):
    k = modelo.Kalman()
    errores, salidas = 0, []
    for w, z in datos:
        hw, _ = await muestra(dut, w, z)
        ref = k.paso(w, z)
        errores += hw != ref
        salidas.append(hw)
        if rng:                                   # huecos al azar entre muestras
            for _ in range(rng.randrange(3)):
                await RisingEdge(dut.clk)
    assert errores == 0, f"{errores} de {len(datos)} muestras distintas del modelo"
    return salidas


@cocotb.test()
async def convergencia(dut):
    """20 s de balanceo con un sesgo de 300 LSB: bit a bit, y el sesgo estimado llega a 300 ± 2 LSB."""
    await arranca(dut)
    salidas = await compara(dut, modelo.estimulo(2000))
    sesgo = salidas[-1][1] / 65536
    assert abs(sesgo - 300) < 2, f"sesgo estimado {sesgo:.2f} LSB"


@cocotb.test()
async def golpes(dut):
    """Tres muestras con un ángulo falso de 30°: se marcan como anomalía y no mueven el ángulo."""
    await arranca(dut)
    marcas = (700, 701, 702)
    datos, verdad = modelo.estimulo(800, semilla=7, golpes=marcas, verdad=True)
    salidas = await compara(dut, datos)
    assert all(salidas[i][2] == 1 for i in marcas), "un golpe no se ha marcado"
    error = max(abs(salidas[i][0] - verdad[i]) for i in marcas) / 13100
    assert error < 0.2, f"durante el golpe el ángulo se aleja {error:.2f}° del verdadero"


@cocotb.test()
async def aleatoria(dut):
    """1500 muestras al azar (semilla 35): w en todo su rango, z con ruido y un 3 % de medidas absurdas,
    y huecos al azar entre muestras."""
    await arranca(dut)
    rng = random.Random(35)
    datos, ang = [], 0
    for _ in range(1500):
        w = rng.randrange(-32768, 32768) if rng.random() < 0.3 else rng.randrange(-400, 400)
        ang += w - 300
        z = ang + rng.randrange(-5000, 5000)
        if rng.random() < 0.03:
            z = rng.randrange(-(1 << 31), 1 << 31)
        datos.append((w, max(-(1 << 31), min((1 << 31) - 1, z))))
    await compara(dut, datos, rng)


@cocotb.test()
async def latencia(dut):
    """Traza del diagrama de tiempos: dos muestras, con la máquina de estados a la vista."""
    t = Traza(dut, ["rst", "val_ent", "est", "c", "val_sal", "theta:s", "k0", "anom"], "40b-kalman-muestra")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(170))
    await arranca(dut, reloj=False)
    k = modelo.Kalman()
    for w, z in modelo.estimulo(2):
        hw, ciclos = await muestra(dut, w, z)
        assert hw == k.paso(w, z)
        assert ciclos <= modelo.LATENCIA_MAX
        dut._log.info(f"latencia {ciclos} ciclos")
    await captura
    t.guarda()
