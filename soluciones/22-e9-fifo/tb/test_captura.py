"""Banco cocotb de 22-e9-fifo (22a con FIFO de 8; ejercicio 9): el IP contra modelo.py, ciclo a ciclo.

Un monitor avanza el modelo en cada flanco con la escritura que el RTL confirma, el SDO del ADC simulado y TREADY,
y compara después del flanco CS_N, SCLK, el flujo AXI-Stream (TVALID, TDATA, TLAST), irq y los contadores; cada
RDATA se compara con lo que el modelo daba en el ciclo del apretón. El ADC (modelo.AdcSerie) responde a CS_N y SCLK
como un AD7476A. Un sumidero baja TREADY al azar (el DMA ocupado).
"""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge, Timer

AQUI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(AQUI))
sys.path.insert(0, str(AQUI / "tb"))
import modelo  # noqa: E402
from maestro import MaestroAxiLite  # noqa: E402

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

R = {k: 4 * v for k, v in modelo.REG.items()}


class Banco:
    def __init__(self, dut, valores, p_ready=1.0, semilla=22):
        self.dut, self.ref, self.adc = dut, modelo.Registrador(), modelo.AdcSerie(valores)
        self.p_ready, self.rng = p_ready, random.Random(semilla)
        self.errores, self.lecturas, self.recibidas, self.ciclos = [], [], [], 0
        dut.adc_sdo.value = 0
        dut.m_axis_tready.value = 1 if p_ready > 0 else 0

    def _mal(self, txt):
        if len(self.errores) < 10:
            self.errores.append(f"ciclo {self.ciclos}: {txt}")

    async def corre(self):
        """Antes del flanco: lee entradas y avanza el modelo; después: compara y pone SDO y TREADY (a 1 ns)."""
        d, ref, rg = self.dut, self.ref, self.dut.regs
        while True:
            await ReadOnly()
            tready = int(d.m_axis_tready.value)
            if int(d.s_axi_lite_rvalid.value) and int(d.s_axi_lite_rready.value):
                esp = self.lecturas.pop(0)
                got = (int(d.s_axi_lite_rdata.value), int(d.s_axi_lite_rresp.value))
                if got != esp:
                    self._mal(f"RDATA/RRESP {got} != {esp}")
            if int(d.s_axi_lite_arvalid.value) and int(d.s_axi_lite_arready.value):
                self.lecturas.append(ref.lee(int(d.s_axi_lite_araddr.value) >> 2))
            if int(d.m_axis_tvalid.value) and tready:
                self.recibidas.append((int(d.m_axis_tdata.value), int(d.m_axis_tlast.value)))
            esc = None
            if int(rg.escribe.value):
                esc = (int(rg.aw_reg.value), int(rg.w_dato.value), int(rg.w_strb.value))
            ref.flanco(esc, int(d.adc_sdo.value), tready)
            await RisingEdge(d.clk)
            await ReadOnly()
            self.ciclos += 1
            for s, v in (("adc_cs_n", ref.cs_n), ("adc_sclk", ref.sclk), ("m_axis_tvalid", ref.tvalid),
                         ("irq", ref.irq())):
                if int(getattr(d, s).value) != v:
                    self._mal(f"{s} {int(getattr(d, s).value)} != {v}")
            if ref.tvalid and (int(d.m_axis_tdata.value), int(d.m_axis_tlast.value)) != (ref.tdata, ref.tlast):
                self._mal(f"TDATA/TLAST {int(d.m_axis_tdata.value)},{int(d.m_axis_tlast.value)} != "
                          f"{ref.tdata},{ref.tlast}")
            if (int(d.muestras.value), int(d.perdidas.value)) != (ref.muestras, ref.perdidas):
                self._mal(f"contadores {int(d.muestras.value)},{int(d.perdidas.value)} != "
                          f"{ref.muestras},{ref.perdidas}")
            # el ADC ve CS_N y SCLK de después del flanco y pone su SDO para el siguiente
            sdo = self.adc.paso(int(d.adc_cs_n.value), int(d.adc_sclk.value))
            await Timer(1, unit="ns")
            d.adc_sdo.value = sdo
            d.m_axis_tready.value = 1 if self.rng.random() < self.p_ready else 0


async def arranca(dut, valores, p_ready=1.0, semilla=22, p=1.0, q=1.0):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroAxiLite(dut, p=p, q=q, semilla=semilla)
    b = Banco(dut, valores, p_ready, semilla)
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    cocotb.start_soon(b.corre())
    return m, b


async def espera(dut, n):
    for _ in range(n):
        await RisingEdge(dut.clk)


def termina(b):
    assert not b.errores, "\n".join(b.errores)
    assert not b.lecturas, "lecturas sin cerrar"


def guarda_json(nombre, datos):
    if os.environ.get("BANCO_SIM", "icarus") != "icarus":
        return
    ruta = REPO / "evidencia" / "trazas" / f"{nombre}.json"
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text(json.dumps(datos, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


@cocotb.test()
async def reset_e_id(dut):
    """Tras el reset: ID, DIVISOR = 4, PERIODO = 1000, LONGITUD = 256; ID y contadores no se escriben."""
    m, b = await arranca(dut, [0])
    assert (await m.lee(R["ID"])) == (modelo.ID, modelo.OKAY)
    assert (await m.lee(R["DIVISOR"]))[0] == 4
    assert (await m.lee(R["PERIODO"]))[0] == 1000
    assert (await m.lee(R["LONGITUD"]))[0] == 256
    for r in ("ID", "MUESTRAS", "PERDIDAS"):
        assert await m.escribe(R[r], 0xFFFF_FFFF) == modelo.OKAY
    assert (await m.lee(R["ID"]))[0] == modelo.ID
    await espera(dut, 4)
    termina(b)


@cocotb.test()
async def adc_y_tramas(dut):
    """Muestras del ADC, en orden, con TLAST cada LONGITUD; traza de una conversión para el diagrama de tiempos."""
    valores = [0xABC, 0x123, 0xFFF, 0x000, 0x5A5, 0x800, 0x7FF]
    m, b = await arranca(dut, valores)
    div = 2
    await m.escribe(R["DIVISOR"], div)
    await m.escribe(R["PERIODO"], modelo.periodo_minimo(div) + 4)
    await m.escribe(R["LONGITUD"], 3)
    await m.escribe(R["CTRL"], 1)
    await espera(dut, 6 * (modelo.periodo_minimo(div) + 4))
    await m.escribe(R["CTRL"], 0)
    await espera(dut, 2 * modelo.periodo_minimo(div))
    datos = [v for v, _ in b.recibidas]
    assert datos == (valores * 2)[:len(datos)] and len(datos) >= 6, datos
    assert [u for _, u in b.recibidas][:6] == [0, 0, 1, 0, 0, 1]
    termina(b)


async def parada(dut, periodos):
    """Patrón, TREADY a 0 durante «periodos» periodos de muestreo y después a 1; devuelve (pérdidas, recibidas)."""
    m, b = await arranca(dut, [0], p_ready=0.0)
    per = modelo.periodo_minimo(1) + 4
    await m.escribe(R["DIVISOR"], 1)
    await m.escribe(R["PERIODO"], per)
    await m.escribe(R["CTRL"], 1 | 2)
    for _ in range(3):                           # hasta la primera muestra
        await RisingEdge(dut.clk)
    while int(dut.muestras.value) == 0:
        await RisingEdge(dut.clk)
    await espera(dut, periodos * per - 2)
    ocup = (await m.lee(R["ESTADO"]))[0] >> 8 & 15
    b.p_ready = 1.0
    await m.escribe(R["CTRL"], 0)
    await espera(dut, 20)
    termina(b)
    return int(dut.perdidas.value), [v for v, _ in b.recibidas], ocup


@cocotb.test()
async def fifo_7_periodos(dut):
    """TREADY a 0 durante 7 periodos de muestreo: la FIFO guarda todo, sin pérdidas y en orden."""
    perd, rec, ocup = await parada(dut, 7)
    assert perd == 0 and rec == list(range(len(rec))) and len(rec) >= 7 and ocup >= 7, (perd, rec, ocup)


@cocotb.test()
async def fifo_9_periodos(dut):
    """TREADY a 0 durante 9 periodos: la novena muestra ya no cabe y se cuenta como perdida."""
    perd, rec, ocup = await parada(dut, 9)
    assert perd >= 1 and ocup == 8, (perd, ocup)


@cocotb.test()
async def aleatoria(dut):
    """Semilla fija: configuraciones, valores del ADC, TREADY y accesos al azar; ciclo a ciclo contra el modelo."""
    rng = random.Random(2224)
    valores = [rng.randrange(4096) for _ in range(64)]
    m, b = await arranca(dut, valores, p_ready=0.7, semilla=2224, p=0.6, q=0.7)
    resumen = []
    for _ in range(6):
        div = rng.randrange(1, 5)
        per = modelo.periodo_minimo(div) + rng.randrange(0, 12)
        lon = rng.randrange(1, 9)
        await m.escribe(R["DIVISOR"], div)
        await m.escribe(R["PERIODO"], per)
        await m.escribe(R["LONGITUD"], lon)
        await m.escribe(R["CTRL"], 1 | (rng.random() < 0.3) << 1, strb=rng.choice([1, 0xF]))
        await espera(dut, rng.randrange(3, 9) * per)
        for r in ("MUESTRAS", "PERDIDAS", "ESTADO", "CTRL"):
            await m.lee(R[r])
        await m.escribe(R["ESTADO"], 1)
        await m.escribe(R["CTRL"], 0)
        await espera(dut, per)
        resumen.append({"div": div, "periodo": per, "longitud": lon})
    guarda_json("22-e9-aleatoria", {"configuraciones": resumen, "muestras": int(dut.muestras.value),
                                  "perdidas": int(dut.perdidas.value), "ciclos": b.ciclos})
    assert int(dut.muestras.value) > 25
    termina(b)
