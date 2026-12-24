"""Banco cocotb de 19b-soc-picorv32: la CPU ejecuta sw/programa.c y se comparan sus
resultados con modelo.py. Los ciclos medidos quedan en evidencia/trazas/19b-ciclos.json."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

HERR = Path(__file__).resolve().parents[3] / "herramientas"
sys.path.insert(0, str(HERR))
from traza import Traza  # noqa: E402

SENALES = ["wb_cyc", "wb_stb", "wb_we", "wb_adr", "wb_dat_w", "wb_ack", "wb_dat_r"]


async def carga_y_arranca(dut, x, w):
    """Escribe los vectores en la RAM por la puerta trasera y suelta el reset."""
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value = 1
    for base, v in ((modelo.DIR_X, x), (modelo.DIR_W, w)):
        for i, p in enumerate(modelo.palabras(v)):
            dut.ram[base // 4 + i].value = p
    for _ in range(4):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def recoge(dut, limite=400_000, traza=None):
    """Lee SALIDA hasta el marcador de fin; si se pide, traza el primer bucle con 19a."""
    vals, ciclo = [], 0
    while True:
        await RisingEdge(dut.clk)
        ciclo += 1
        await ReadOnly()
        assert not int(dut.trap.value), "la CPU se ha parado (trap)"
        assert ciclo < limite, "el programa no termina"
        if int(dut.salida_val.value):
            vals.append(dut.salida.value.to_unsigned())
            if vals[-1] == modelo.FIN:
                return vals, ciclo
            if traza is not None and len(vals) == 3:   # acaba la versión en software
                cocotb.start_soon(traza.captura(400))


def comprueba(vals, x, w):
    """Compara bit a bit con el modelo; devuelve las medidas de cada talla."""
    esperado = modelo.resultados(x, w)
    assert len(vals) == 7 * len(esperado) + 1, f"{len(vals)} salidas"
    medidas = []
    for k, (n, p, res) in enumerate(esperado):
        s, cs, is_, h, ch, ih, r = vals[7 * k:7 * k + 7]
        assert s == p & 0xFFFFFFFF, f"n={n}: software {s:#x} != {p & 0xFFFFFFFF:#x}"
        assert h == p & 0xFFFFFFFF, f"n={n}: acelerador {h:#x} != {p & 0xFFFFFFFF:#x}"
        assert r == res, f"n={n}: RES {r} != {res}"
        medidas.append({"n": n, "ciclos_sw": cs, "instr_sw": is_, "ciclos_hw": ch,
                        "instr_hw": ih})
    return medidas


@cocotb.test()
async def aleatoria(dut):
    """Vectores int8 al azar (semilla 19): software y acelerador contra el modelo."""
    rng = random.Random(19)
    x = [rng.randrange(-128, 128) for _ in range(256)]
    w = [rng.randrange(-128, 128) for _ in range(256)]
    t = Traza(dut, ["rst"] + SENALES, "19b-soc-bus")
    await carga_y_arranca(dut, x, w)
    vals, total = await recoge(dut, traza=t)
    medidas = comprueba(vals, x, w)
    assert len(t.datos["wb_adr"]) == 400
    t.guarda()
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        d = HERR.parent / "evidencia" / "trazas"
        d.mkdir(parents=True, exist_ok=True)
        (d / "19b-ciclos.json").write_text(json.dumps(
            {"semilla": 19, "ciclos_totales": total, "medidas": medidas}, indent=1) + "\n")


@cocotb.test()
async def extremos(dut):
    """Todo −128 (el mayor producto) y luego signos alternos: sin desbordar ni errar."""
    x = [-128] * 256
    w = [-128] * 128 + [127, -128] * 64
    await carga_y_arranca(dut, x, w)
    vals, _ = await recoge(dut)
    comprueba(vals, x, w)
