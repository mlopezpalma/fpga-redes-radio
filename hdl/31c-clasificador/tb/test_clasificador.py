"""Banco cocotb del clasificador: rasgos, clase y logit de cada trama iguales al modelo, bit a bit."""
import random
import sys
from pathlib import Path

import cocotb
import numpy as np
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ReadOnly

import entrena
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.val_ent.value = 0
    dut.x.value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, salidas):
    while True:
        await RisingEdge(dut.clk)
        await ReadOnly()
        if dut.val_sal.value == 1:
            f = [getattr(dut, f"f{i}").value.to_signed() for i in range(4)]
            salidas.append((f, int(dut.clase.value), dut.punt.value.to_signed()))


async def pasa(dut, tramas, rng=None):
    """Envía las tramas seguidas y compara cada salida con el modelo; devuelve las clases."""
    ref = modelo.Clasificador()
    esperadas = []
    salidas = []
    cocotb.start_soon(recoge(dut, salidas))
    for t in tramas:
        for x in t:
            dut.x.value, dut.val_ent.value = x, 1
            await RisingEdge(dut.clk)
            dut.val_ent.value = 0
            for _ in range(rng.randrange(0, 3) if rng else 0):
                await RisingEdge(dut.clk)
            r = ref.muestra(x)
            if r:
                esperadas.append(r)
    for _ in range(100):
        await RisingEdge(dut.clk)
    assert len(salidas) == len(esperadas), f"{len(salidas)} tramas en el hardware, {len(esperadas)} en el modelo"
    for k, (s, e) in enumerate(zip(salidas, esperadas)):
        assert s == e, f"trama {k}: hardware {s}, modelo {e}"
    return [s[1] for s in salidas]


@cocotb.test()
async def una_de_cada(dut):
    """Una trama de cada clase: igual que el modelo y bien clasificada."""
    await arranca(dut)
    rng = np.random.default_rng(260)
    clases = await pasa(dut, [entrena.trama(c, rng) for c in range(4)])
    assert clases == [0, 1, 2, 3], clases


@cocotb.test()
async def aleatoria(dut):
    """40 tramas de clases al azar (semilla 26), con huecos de 0 a 2 ciclos entre muestras."""
    await arranca(dut)
    rng = random.Random(26)
    gen = np.random.default_rng(26)
    tramas = [entrena.trama(rng.randrange(4), gen) for _ in range(40)]
    await pasa(dut, tramas, rng)


@cocotb.test()
async def extremos(dut):
    """Tramas a fondo de escala (-32768 y 32767 alternos) y a cero: sin desbordar los acumuladores."""
    await arranca(dut)
    await pasa(dut, [[-32768, 32767] * (modelo.N // 2), [0] * modelo.N, [-32768] * modelo.N])


@cocotb.test()
async def cierre(dut):
    """Traza para el diagrama de tiempos: el cierre de una trama y la red calculando."""
    await arranca(dut)
    rng = np.random.default_rng(261)
    t = Traza(dut, ["val_ent", "cierra", "est", "o", "e", "acc:s", "val_sal", "clase"], "31c-clasificador-cierre")
    trama = entrena.trama(1, rng)
    for x in trama[:-4]:
        dut.x.value, dut.val_ent.value = x, 1
        await RisingEdge(dut.clk)
    captura = cocotb.start_soon(t.captura(80))
    for x in trama[-4:]:
        dut.x.value, dut.val_ent.value = x, 1
        await RisingEdge(dut.clk)
    dut.val_ent.value = 0
    await captura
    t.guarda()
    assert int(dut.clase.value) == 1
