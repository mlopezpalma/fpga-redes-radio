"""Banco cocotb de 15a-histograma: compara cuenta, val_cuenta y listo con el modelo en cada ciclo."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, ReadOnly, RisingEdge, Timer
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

B, W = 10, 18   # los de fpga.yaml
N = 1 << B


def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start(start_high=False))
    dut.rst.value, dut.val.value, dut.dato.value, dut.lee.value, dut.dir.value = 1, 0, 0, 0, 0


async def ejecuta(dut, entradas, estado):
    """Una entrada (rst, val, dato, lee, dir) por ciclo; cada salida se compara con el modelo."""
    ref = modelo.histograma(entradas, B, W, estado=estado)
    errores = 0
    for k, (rst, val, dato, lee, dr) in enumerate(entradas):
        dut.rst.value, dut.val.value, dut.dato.value = rst, val, dato
        dut.lee.value, dut.dir.value = lee, dr
        await RisingEdge(dut.clk)
        await ReadOnly()
        cuenta, vc, listo = ref[k]
        errores += int(dut.val_cuenta.value) != vc or int(dut.listo.value) != listo
        if cuenta is not None and vc:
            errores += dut.cuenta.value.to_unsigned() != cuenta
        await Timer(1, unit="ns")
    assert errores == 0, f"{errores} ciclos distintos del modelo"


def borrado():
    return [(1, 0, 0, 0, 0)] * 2 + [(0, 0, 0, 0, 0)] * (N + 2)


def lectura(dirs):
    return [(0, 0, 0, 1, d) for d in dirs] + [(0, 0, 0, 0, 0)] * 2


@cocotb.test()
async def borra_al_arrancar(dut):
    """listo sube tras borrar las 2^B casillas, y todas leen cero."""
    arranca(dut)
    est = {}
    await ejecuta(dut, borrado() + lectura(range(N)), est)
    assert all(est["mem"][k] == 0 for k in range(N))


@cocotb.test()
async def muestra_constante(dut):
    """300 muestras iguales seguidas: cada lectura choca con la escritura anterior (peor caso)."""
    arranca(dut)
    est = {}
    ent = borrado() + [(0, 1, 77, 0, 0)] * 300 + [(0, 1, 76, 0, 0), (0, 1, 77, 0, 0)] * 20
    await ejecuta(dut, ent + lectura([75, 76, 77, 78]), est)
    assert est["mem"][77] == 320 and est["mem"][76] == 20


@cocotb.test()
async def lectura_y_muestra_a_la_vez(dut):
    """Una consulta de la casilla que se acaba de escribir también se anticipa; val gana a lee."""
    arranca(dut)
    est = {}
    ent = borrado() + [(0, 1, 9, 0, 0), (0, 0, 0, 1, 9), (0, 1, 9, 1, 3), (0, 0, 0, 1, 9),
                       (0, 1, 4, 0, 0), (0, 1, 9, 0, 0), (0, 0, 0, 1, 4)]
    await ejecuta(dut, ent + lectura([9, 4]), est)


@cocotb.test()
async def satura(dut):
    """2^W + 10 muestras en la misma casilla: la cuenta se queda en 2^W − 1."""
    arranca(dut)
    est = {}
    await ejecuta(dut, borrado(), est)
    dut.val.value, dut.dato.value = 1, 512
    await ClockCycles(dut.clk, (1 << W) + 10)
    await Timer(1, unit="ns")
    # el estado del modelo tras la ráfaga, sin recorrerla ciclo a ciclo en el banco
    est["mem"] = dict(est["mem"])
    est["mem"][512] = (1 << W) - 1
    est.update(q=None, a1=512, v1=1, r1=0, aw=512, nw=(1 << W) - 1, vw=1)
    await ejecuta(dut, [(0, 0, 0, 0, 0)] * 3 + lectura([511, 512, 513]), est)
    assert est["mem"][512] == (1 << W) - 1


@cocotb.test()
async def aleatoria(dut):
    """6000 ciclos al azar (semilla 15): muestras de una gaussiana estrecha (muchos choques), consultas y huecos."""
    arranca(dut)
    est = {}
    rng = random.Random(15)
    ent = borrado()
    for _ in range(6000):
        x = min(N - 1, max(0, int(round(rng.gauss(500, 1.5)))))
        ent.append((0, int(rng.random() < 0.8), x, int(rng.random() < 0.3), rng.randrange(490, 510)))
    ent += lectura(range(490, 512))
    await ejecuta(dut, ent, est)


@cocotb.test()
async def traza_choque(dut):
    """Traza del diagrama de tiempos: tres muestras iguales seguidas, otra distinta y la consulta."""
    t = Traza(dut, ["rst", "listo", "val", "dato", "a1", "q", "fwd", "vw", "nw", "lee", "cuenta", "val_cuenta"],
              "15a-histograma-choque")
    arranca(dut)
    est = {}
    await ejecuta(dut, borrado(), est)
    captura = cocotb.start_soon(t.captura(14))
    ent = [(0, 0, 0, 0, 0), (0, 1, 5, 0, 0), (0, 1, 5, 0, 0), (0, 1, 5, 0, 0), (0, 1, 6, 0, 0),
           (0, 1, 5, 0, 0), (0, 0, 0, 0, 0), (0, 0, 0, 1, 5), (0, 0, 0, 1, 6)] + [(0, 0, 0, 0, 0)] * 5
    await ejecuta(dut, ent, est)
    await captura
    t.guarda()
