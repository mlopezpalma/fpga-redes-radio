"""Banco de la solución 23.9: el mismo banco de 24a con la dirección {fila, columna, banco}."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.triggers import RisingEdge

sys.path.append(str(Path(__file__).resolve().parents[3] / "hdl" / "24a-sdram" / "tb"))
import modelo  # noqa: E402  (el de esta solución: va antes en sys.path)
from banco_sdram import Banco, guarda  # noqa: E402

RES = {}


@cocotb.test()
async def dirigida(dut):
    """Aciertos, conflicto, otro banco y máscaras, con el nuevo reparto."""
    b = Banco(dut)
    await b.arranca()
    d = modelo.dir_palabra
    for esc, a, dato, mas in [(1, d(5, 0, 0), 0x11111111, 0), (1, d(5, 1, 0), 0x22222222, 0), (0, d(5, 0, 0), 0, 0),
                              (0, d(5, 1, 0), 0, 0), (0, d(9, 0, 0), 0, 0), (0, d(5, 0, 0), 0, 0),
                              (1, d(7, 3, 255), 0xAABBCCDD, 0b0101), (0, d(7, 3, 255), 0, 0)]:
        await b.pide(esc, a, dato, mas)
    await b.vacia()


@cocotb.test()
async def secuencial(dut):
    """4096 lecturas consecutivas: ahora recorren los cuatro bancos a la vez."""
    b = Banco(dut)
    await b.arranca()
    r = await b.caudal(range(4096))
    b.sd.fin(b.ciclo)
    b.comprueba()
    r["act"] = b.sd.cuenta["ACT"]
    RES["secuencial"] = r
    dut._log.info(f"secuencial: {r}")


@cocotb.test()
async def aleatoria(dut):
    """3000 accesos al azar con semilla 23 y 2000 lecturas al azar seguidas."""
    b = Banco(dut, semilla=23)
    await b.arranca()
    rng = random.Random(23)
    for _ in range(3000):
        a = rng.randrange(1 << 21)
        if rng.random() < 0.5:
            await b.pide(1, a, rng.getrandbits(32), rng.choice([0, 0, rng.randrange(16)]))
        else:
            await b.pide(0, a)
        for _ in range(rng.choice([0, 0, 1])):
            await RisingEdge(dut.clk)
    await b.vacia()
    r = await b.caudal([rng.randrange(1 << 21) for _ in range(2000)])
    b.sd.fin(b.ciclo)
    b.comprueba()
    RES["aleatoria"] = r
    dut._log.info(f"aleatoria: {r}")
    guarda("24-e9-caudal", RES)
