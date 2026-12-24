"""Banco cocotb del maestro SPI: SCK, MOSI y CS_N ciclo a ciclo contra modelo.py, y un esclavo ideal
de los cuatro modos, escrito aparte, que comprueba lo que recibe y lo que contesta."""
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, Edge, FallingEdge, ReadOnly, RisingEdge
from cocotb.utils import get_sim_time
import modelo

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from traza import Traza  # noqa: E402


class Esclavo:
    """Registro de desplazamiento: cambia MISO en el flanco de cambio y lee MOSI en el de muestreo."""

    def __init__(self, dut, respuesta):
        self.dut, self.bits, self.recibido = dut, [(b >> (7 - i)) & 1 for b in respuesta for i in range(8)], []
        self.modo, self.t_cs = (0, 0), -1
        cocotb.start_soon(self._cs())
        cocotb.start_soon(self._sck())

    def _saca(self):
        # el bit que toca es el siguiente al último muestreado: no se adelanta entre transacciones
        k = len(self.recibido)
        self.dut.miso.value = self.bits[k] if k < len(self.bits) else 0

    async def _cs(self):
        while True:
            await FallingEdge(self.dut.cs_n)
            self.t_cs = get_sim_time("ns")
            if self.modo[1] == 0:
                self._saca()

    async def _sck(self):
        while True:
            await Edge(self.dut.sck)
            if self.dut.cs_n.value or get_sim_time("ns") == self.t_cs:
                continue   # SCK toma su nivel de reposo a la vez que baja cs_n: no es un flanco
            cpol, cpha = self.modo
            primero = int(self.dut.sck.value) != cpol      # sale del reposo: flanco de ida
            if primero != bool(cpha):                       # muestreo
                self.recibido.append(int(self.dut.mosi.value))
            else:
                self._saca()


async def corre(dut, palabras, n, esclavo, traza=None):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    dut.rst.value, dut.inicio.value, dut.miso.value = 1, 0, 0
    dut.tx_dato.value, dut.ultimo.value, dut.cpol.value, dut.cpha.value, dut.div.value = 0, 0, 0, 0, 1
    await ClockCycles(dut.clk, 3)
    cola, listo = list(palabras), 1
    medido = {k: [] for k in ("sck", "mosi", "cs_n", "rx_val", "rx_dato")}
    if traza:
        cocotb.start_soon(traza.captura(n))
    for c in range(n):
        await FallingEdge(dut.clk)
        dut.rst.value = 0
        p = cola[0] if cola and cola[0]["c"] <= c else None
        dut.inicio.value = int(p is not None)
        if p:
            dut.tx_dato.value, dut.ultimo.value, dut.div.value = p["dato"], p["ultimo"], p["div"]
            dut.cpol.value, dut.cpha.value = p["cpol"], p["cpha"]
            if listo:
                esclavo.modo = (p["cpol"], p["cpha"])
        await RisingEdge(dut.clk)
        await ReadOnly()
        if p and listo:
            cola.pop(0)
        listo = int(dut.listo.value)
        for k in medido:
            medido[k].append(int(getattr(dut, k).value))
    return medido


def compara(medido, palabras, n, esclavo):
    ref = modelo.simula(palabras, n)
    for k in ref:
        malos = [c for c in range(n) if ref[k][c] != medido[k][c]]
        assert not malos, f"{k} distinto del modelo en los ciclos {malos[:5]}"
    rx = [medido["rx_dato"][c] for c in range(n) if medido["rx_val"][c]]
    assert rx == [p["miso"] for p in palabras], "el maestro no recibe lo que contesta el esclavo"
    enviados = [sum(b << (7 - i) for i, b in enumerate(esclavo.recibido[8 * k:8 * k + 8]))
                for k in range(len(esclavo.recibido) // 8)]
    assert enviados == [p["dato"] for p in palabras], "el esclavo no recibe lo que envía el maestro"


def palabra(c, dato, miso, modo=0, div=2, ultimo=1):
    cpol, cpha = modelo.MODOS[modo]
    return dict(c=c, dato=dato, miso=miso, cpol=cpol, cpha=cpha, div=div, ultimo=ultimo)


@cocotb.test()
async def cuatro_modos(dut):
    """Una palabra en cada modo, con div = 2."""
    ps = [palabra(5 + 50 * m, 0xA5 ^ m, 0x3C ^ (m << 4), modo=m) for m in range(4)]
    n = 220
    esc = Esclavo(dut, [p["miso"] for p in ps])
    medido = await corre(dut, ps, n, esc)
    compara(medido, ps, n, esc)


@cocotb.test()
async def transaccion(dut):
    """Lectura de una flash SPI: 0x03, tres bytes de dirección y dos de dato con cs_n bajo todo el rato."""
    tx = [0x03, 0x01, 0x23, 0x45, 0x00, 0x00]
    rx = [0xFF, 0xFF, 0xFF, 0xFF, 0xC3, 0x5A]
    ps = [palabra(2, t, r, modo=0, div=1, ultimo=int(k == 5)) for k, (t, r) in enumerate(zip(tx, rx))]
    n = 6 * 20 + 20
    esc = Esclavo(dut, rx)
    medido = await corre(dut, ps, n, esc)
    compara(medido, ps, n, esc)
    bajo = [c for c in range(n) if medido["cs_n"][c] == 0]
    assert bajo == list(range(bajo[0], bajo[-1] + 1)), "cs_n sube entre palabras"


@cocotb.test()
async def aleatoria(dut):
    """150 palabras al azar (semilla 29): modo, div de 1 a 5, último o no y huecos entre ellas."""
    rng = random.Random(29)
    ps, c, modo = [], 2, 0
    for k in range(150):
        if not ps or ps[-1]["ultimo"]:
            modo, div = rng.randrange(4), rng.randint(1, 5)   # el modo y div cambian solo con cs_n alto
        ps.append(palabra(c, rng.randrange(256), rng.randrange(256), modo, div, int(rng.random() < 0.5)))
        c += rng.randint(0, 3 * 16 * div)
    n = c + 16 * 5 * 2 + 40
    esc = Esclavo(dut, [p["miso"] for p in ps])
    medido = await corre(dut, ps, n, esc)
    compara(medido, ps, n, esc)


@cocotb.test()
async def ondas(dut):
    """Traza para el diagrama de tiempos: modo 0 y modo 3, div = 1."""
    t = Traza(dut, ["cs_n", "sck", "mosi", "miso", "rx_val", "rx_dato"], "34b-spi-modos")
    ps = [palabra(1, 0xB2, 0x6D, modo=0, div=1), palabra(24, 0xB2, 0x6D, modo=3, div=1)]
    n = 46
    esc = Esclavo(dut, [p["miso"] for p in ps])
    medido = await corre(dut, ps, n, esc, traza=t)
    compara(medido, ps, n, esc)
    t.guarda()
