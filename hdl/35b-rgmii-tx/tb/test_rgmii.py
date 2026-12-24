"""Banco de 35b-rgmii-tx (núcleo udp_rgmii): rehace los bytes desde los dos nibbles y los compara con la
trama del modelo de 35a-udp y con struct + zlib.crc32."""
import random
import struct
import sys
import zlib
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo as M

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402

U = M.UDP


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 8, unit="ns").start())
    dut.rst.value = 1
    dut.escribe.value = 0
    dut.envia.value = 0
    dut.dir.value = 0
    dut.dato.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def escribe(dut, carga):
    for k, b in enumerate(carga):
        dut.escribe.value, dut.dir.value, dut.dato.value = 1, k, b
        await RisingEdge(dut.clk)
    dut.escribe.value = 0


async def recoge(dut, maximo=3000):
    """Bytes de una trama rehechos desde la línea RGMII; comprueba TX_CTL en los dos flancos."""
    nib = []
    for _ in range(maximo):
        await RisingEdge(dut.clk)
        await ReadOnly()
        sub, baj = int(dut.ctl_sub.value), int(dut.ctl_baj.value)
        assert sub == baj, "TX_CTL distinto en los dos flancos: error de transmisión"
        if sub:
            nib += [int(dut.d_sub.value), int(dut.d_baj.value)]
        elif nib:
            break
    return bytes(nib[2 * k] | (nib[2 * k + 1] << 4) for k in range(len(nib) // 2))


def referencia(carga, ident):
    cuerpo = U.cabecera(ident, len(carga)) + carga
    return U.PREAMBULO + cuerpo + struct.pack("<I", zlib.crc32(cuerpo))


async def una(dut, carga, ident):
    await escribe(dut, carga)
    rec = cocotb.start_soon(recoge(dut))
    dut.envia.value = 1
    await RisingEdge(dut.clk)
    dut.envia.value = 0
    t = await rec
    assert t == U.trama(carga, ident), f"trama {ident} distinta del modelo"
    assert t == referencia(carga, ident), f"trama {ident} distinta de struct + zlib"
    assert M.nibbles(t)[:16] == [5] * 15 + [0xD], "preámbulo y SFD en la línea"
    await RisingEdge(dut.clk)
    while int(dut.ocupado.value):
        await RisingEdge(dut.clk)


@cocotb.test()
async def dirigida(dut):
    await arranca(dut)
    await una(dut, bytes(range(U.LONG)), 0)


@cocotb.test()
async def aleatoria(dut):
    """Seis tramas con carga al azar (semilla 30)."""
    rng = random.Random(30)
    await arranca(dut)
    for ident in range(6):
        await una(dut, bytes(rng.randrange(256) for _ in range(U.LONG)), ident)


@cocotb.test()
async def traza(dut):
    """Traza del arranque de una trama en la línea RGMII (para el diagrama de tiempos)."""
    await arranca(dut)
    await escribe(dut, bytes(range(U.LONG)))
    t = Traza(dut, ["envia", "ctl_sub", "ctl_baj", "d_sub", "d_baj"], "35b-rgmii-arranque")
    captura = cocotb.start_soon(t.captura(24))
    dut.envia.value = 1
    await RisingEdge(dut.clk)
    dut.envia.value = 0
    await captura
    t.guarda()
