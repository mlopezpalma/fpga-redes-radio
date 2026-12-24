"""Banco cocotb de la UART: salidas contra modelo.py ciclo a ciclo y bytes contra un emisor ideal."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, Edge, First, ReadOnly, RisingEdge
from cocotb.utils import get_sim_time
import modelo

HERR = Path(__file__).resolve().parents[3] / "herramientas"
sys.path.insert(0, str(HERR))
from traza import Traza  # noqa: E402

PER = 37   # ns: unos 27 MHz


class Banco:
    """Reloj y monitores una sola vez; reinicia() pone el diseño a cero y cuenta los ciclos como modelo.py:
    el ciclo 0 es el primer flanco sin reset."""

    def __init__(self, dut):
        self.dut, self.tx, self.rx = dut, [], []
        cocotb.start_soon(Clock(dut.clk, PER, unit="ns").start())
        cocotb.start_soon(self._mira_tx())
        cocotb.start_soon(self._mira_rx())

    async def reinicia(self, tx_val=0):
        d = self.dut
        d.rst.value, d.rxd.value, d.tx_val.value, d.tx_dato.value = 1, 1, 0, 0
        await ClockCycles(d.clk, 3)
        d.rst.value, d.tx_val.value = 0, tx_val
        self.t_1, self.ultimo = get_sim_time("ns"), -1
        self.tx.clear()
        self.rx.clear()

    def ciclo(self):
        return round((get_sim_time("ns") - self.t_1) / PER) - 1

    async def _mira_tx(self):
        while True:
            await Edge(self.dut.txd)
            if not self.dut.rst.value:
                self.tx.append((self.ciclo(), int(self.dut.txd.value)))

    async def _mira_rx(self):
        d = self.dut
        while True:
            await First(RisingEdge(d.rx_val), RisingEdge(d.rx_err))
            await ReadOnly()
            self.rx.append((self.ciclo(), int(d.rx_dato.value) if d.rx_val.value else None))

    async def conduce(self, niveles):
        """rxd toma niveles[c] en el flanco c (se escribe justo después del flanco c − 1)."""
        previo = 1
        for c, v in enumerate(niveles):
            if v != previo:
                if c - 1 > self.ultimo:
                    await ClockCycles(self.dut.clk, c - 1 - self.ultimo)
                    self.ultimo = c - 1
                self.dut.rxd.value = v
                previo = v

    async def espera(self, n):
        """Avanza hasta pasar el flanco n − 1."""
        if n - 1 > self.ultimo:
            await ClockCycles(self.dut.clk, n - 1 - self.ultimo)
            self.ultimo = n - 1


def flancos(niveles):
    return [(c, v) for c, v in enumerate(niveles) if v != (niveles[c - 1] if c else 1)]


@cocotb.test()
async def emisor(dut):
    """Cuatro bytes seguidos: cada flanco de txd en el ciclo exacto del modelo, y cada bit de OS ticks."""
    datos = [0x55, 0xA3, 0x00, 0xFF]
    n = 4 * 10 * 240 + 400
    b = Banco(dut)
    await b.reinicia(tx_val=1)
    dut.tx_dato.value = datos[0]
    txd, acept, _ = modelo.simula(n, tx=datos)
    for c, x in acept[1:]:                 # cambia el byte ofrecido antes de cada aceptación
        await b.espera(c)
        dut.tx_dato.value = x
    await b.espera(acept[-1][0] + 1)       # tras el último, tx_val baja
    dut.tx_val.value = 0
    await b.espera(n)
    assert b.tx == flancos(txd), f"{b.tx[:6]} frente a {flancos(txd)[:6]}"
    # física: los flancos de una trama de 0x55 están a OS ticks, unos 234 ciclos
    t = [c for c, _ in b.tx[:10]]
    assert all(abs((t2 - t1) - modelo.periodo_bit()) <= 1 for t1, t2 in zip(t, t[1:]))


@cocotb.test()
async def bucle(dut):
    """txd conectado a rxd: los bytes vuelven iguales y en los ciclos del modelo."""
    datos = [0x00, 0xFF, 0x5A, 0x81, 0x7E]
    n = 5 * 10 * 240 + 600
    b = Banco(dut)
    await b.reinicia(tx_val=1)
    dut.tx_dato.value = datos[0]

    async def eco():
        while True:
            await Edge(dut.txd)
            dut.rxd.value = dut.txd.value
    cocotb.start_soon(eco())
    txd, acept, _ = modelo.simula(n, tx=datos)
    for c, x in acept[1:]:
        await b.espera(c)
        dut.tx_dato.value = x
    await b.espera(acept[-1][0] + 1)
    dut.tx_val.value = 0
    await b.espera(n)
    _, _, rec = modelo.simula(n, rxd=[1] + txd[:-1])
    assert b.rx == rec and [x for _, x in rec] == datos, f"{b.rx} frente a {rec}"


async def recibe(b, bytes_, eps, fase):
    """Emisor ideal con un reloj (1 + eps) veces más rápido que el del receptor."""
    T = modelo.periodo_bit() / (1 + eps)
    n = int(fase + len(bytes_) * 10 * T + 2 * modelo.periodo_bit())
    v = modelo.onda(bytes_, T, fase, n)
    _, _, rec = modelo.simula(n, rxd=v)
    await b.reinicia()
    await b.conduce(v)
    await b.espera(n)
    return rec


@cocotb.test()
async def aleatoria(dut):
    """40 bytes al azar (semilla 29) con desajustes de ±2 % y fases al azar: como el modelo y sin errores."""
    rng = random.Random(29)
    b = Banco(dut)
    for k in range(8):
        datos = [rng.randrange(256) for _ in range(5)]
        eps, fase = rng.uniform(-0.02, 0.02), rng.uniform(5, 300)
        rec = await recibe(b, datos, eps, fase)
        assert b.rx == rec, f"{b.rx} frente a {rec}"
        assert [x for _, x in rec] == datos


@cocotb.test()
async def tolerancia(dut):
    """Barrido del desajuste de reloj: el diseño falla donde falla el modelo; la frontera se guarda."""
    filas = []
    fases = [1.0, 5.0, 9.0, 13.0]   # ciclos: el flanco de arranque cae en sitios distintos entre ticks
    b = Banco(dut)
    for i in range(-16, 17):
        eps = i * 0.005
        for f in fases:
            rec = await recibe(b, [0x55, 0x55, 0x55], eps, f)
            assert b.rx == rec, f"eps={eps}: {b.rx} frente a {rec}"
            ok = [x for _, x in rec] == [0x55] * 3
            filas.append((round(eps, 4), f, ok))
    lim = modelo.tolerancia(modelo.OS)
    assert all(ok for e, _, ok in filas if abs(e) <= 0.9 * lim)
    assert not any(ok for e, _, ok in filas if abs(e) >= 1.4 * lim)
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        ruta = Path(__file__).resolve().parents[3] / "evidencia" / "trazas" / "34a-uart-tolerancia.json"
        ruta.parent.mkdir(parents=True, exist_ok=True)
        ruta.write_text(json.dumps({"os": modelo.OS, "filas": filas}) + "\n", encoding="utf-8")


@cocotb.test()
async def trama(dut):
    """Traza para el diagrama de tiempos: un byte por el bucle txd → rxd."""
    t = Traza(dut, ["tick", "txd", "rx", "estado", "crx", "nbit", "rx_val", "rx_dato"], "34a-uart-trama")
    b = Banco(dut)
    await b.reinicia(tx_val=1)
    dut.tx_dato.value = 0x4B

    async def eco():
        while True:
            await Edge(dut.txd)
            dut.rxd.value = dut.txd.value
    cocotb.start_soon(eco())
    captura = cocotb.start_soon(t.captura(2500))
    await ClockCycles(dut.clk, 2)
    dut.tx_val.value = 0
    await captura
    t.guarda()
