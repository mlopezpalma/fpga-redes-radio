"""Banco de 21-e10 (solución): el de 21a, más la prueba de CTRL.POL.

Un monitor avanza el modelo en cada flanco con la escritura que el RTL confirma
en él y compara, después del flanco, las salidas pwm_o e irq, la cuenta y los
registros; cada RDATA y BRESP se comparan con lo que el modelo daba en el ciclo
del apretón. El maestro es el de 13a, con VALID retrasados y READY al azar.
"""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

AQUI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(AQUI))
import genera  # noqa: E402
import modelo  # noqa: E402
from maestro import MaestroAxiLite  # noqa: E402

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

CAMPOS = [("ctrl_en", "CTRL", "EN"), ("ctrl_irq_en", "CTRL", "IRQ_EN"),
          ("ctrl_presc", "CTRL", "PRESC"), ("ctrl_pol", "CTRL", "POL"), ("estado_fin", "ESTADO", "FIN"),
          ("periodo", "PERIODO", "VALOR")] + [
          (f"cmp{i}", f"CMP{i}", "VALOR") for i in range(4)]


class Monitor:
    def __init__(self, dut):
        self.dut, self.ref = dut, modelo.Periferico()
        self.errores, self.lecturas, self.respuestas = [], [], []
        self.ciclos, self.fines = 0, []

    def _mal(self, txt):
        if len(self.errores) < 10:
            self.errores.append(f"ciclo {self.ciclos}: {txt}")

    async def corre(self):
        d, ref, rg = self.dut, self.ref, self.dut.regs
        await ReadOnly()
        while True:
            # señales de antes del flanco
            if int(d.s_axi_rvalid.value) and int(d.s_axi_rready.value):
                esp = self.lecturas.pop(0)
                got = (int(d.s_axi_rdata.value), int(d.s_axi_rresp.value))
                if got != esp:
                    self._mal(f"RDATA/RRESP {got} != {esp}")
            if int(d.s_axi_bvalid.value) and int(d.s_axi_bready.value):
                esp = self.respuestas.pop(0)
                if int(d.s_axi_bresp.value) != esp:
                    self._mal(f"BRESP {int(d.s_axi_bresp.value)} != {esp}")
            if int(d.s_axi_arvalid.value) and int(d.s_axi_arready.value):
                self.lecturas.append(ref.lee(int(d.s_axi_araddr.value) >> 2))
            esc = None
            if int(rg.escribe.value):
                esc = (int(rg.aw_reg.value), int(rg.w_dato.value),
                       int(rg.w_strb.value))
            if ref.fin_set():
                self.fines.append(self.ciclos)
            resp = ref.flanco(esc)
            if resp is not None:
                self.respuestas.append(resp)
            await RisingEdge(d.clk)
            await ReadOnly()
            self.ciclos += 1
            # estado de después del flanco
            if int(d.pwm_o.value) != ref.pwm:
                self._mal(f"pwm_o {int(d.pwm_o.value):04b} != {ref.pwm:04b}")
            if int(d.irq.value) != ref.irq():
                self._mal(f"irq {int(d.irq.value)} != {ref.irq()}")
            if int(d.nucleo.cuenta.value) != ref.cuenta:
                self._mal(f"cuenta {int(d.nucleo.cuenta.value)} != {ref.cuenta}")
            for s, reg, campo in CAMPOS:
                if int(getattr(rg, s).value) != ref.regs.campo(reg, campo):
                    self._mal(f"{s} {int(getattr(rg, s).value)} != "
                              f"{ref.regs.campo(reg, campo)}")


async def arranca(dut, p=1.0, q=1.0, semilla=21):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    m = MaestroAxiLite(dut, p, q, semilla)
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    mon = Monitor(dut)
    cocotb.start_soon(mon.corre())
    await RisingEdge(dut.clk)
    return m, mon


async def termina(dut, mon, ciclos=4):
    for _ in range(ciclos):
        await RisingEdge(dut.clk)
    assert not mon.errores, "\n".join(mon.errores)
    assert not mon.lecturas and not mon.respuestas, "transacciones sin cerrar"


def guarda_json(nombre, datos):
    if True:                           # 21-e10: no pisa las trazas de 21a
        return
    ruta = REPO / "evidencia" / "trazas" / f"{nombre}.json"
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text(json.dumps(datos, ensure_ascii=False, indent=1) + "\n",
                    encoding="utf-8")


@cocotb.test()
async def generado_al_dia(dut):
    """rtl/pwm_regs.v, la cabecera C, la tabla e IP-XACT salen del YAML actual."""
    assert genera.distintos() == [], genera.distintos()
    h = (AQUI / "sw" / "pwm_regs.h").read_text(encoding="utf-8")
    for r in genera.lee()["registros"]:
        assert f"#define PWM_{r['nombre']}_OFS 0x{r['desp']:02X}u" in h


@cocotb.test()
async def reset_e_id(dut):
    """Las 16 direcciones tras el reset: ID, PERIODO = 0xFFFF y SLVERR fuera."""
    m, mon = await arranca(dut)
    vistos = {}
    for i in range(16):
        vistos[i] = await m.lee(4 * i)
    assert vistos[0][:2] == (0x21A0_0100, modelo.OKAY)
    assert vistos[3][:2] == (0xFFFF, modelo.OKAY)
    assert all(vistos[i][1] == modelo.SLVERR for i in range(9, 16))
    await termina(dut, mon)


@cocotb.test()
async def bytes_y_errores(dut):
    """WSTRB por byte, escrituras ignoradas en ID y CUENTA, SLVERR fuera."""
    m, mon = await arranca(dut)
    for strb in range(16):
        for d in (0x04, 0x0C, 0x14):
            await m.escribe(d, 0x5A5A_5A5A ^ (strb * 0x0101_0101), strb)
            await m.lee(d)
    for d in (0x00, 0x10):
        resp, _ = await m.escribe(d, 0xFFFF_FFFF)
        assert resp == modelo.OKAY
    resp, _ = await m.escribe(0x24, 1)
    assert resp == modelo.SLVERR
    await m.escribe(0x04, 0)          # deja el contador parado
    await termina(dut, mon)


@cocotb.test()
async def pwm_ciclos(dut):
    """PRESC = 2, PERIODO = 9: periodo de 30 ciclos y trabajo CMP/10."""
    m, mon = await arranca(dut)
    presc, periodo, cmps = 2, 9, [0, 3, 10, 12]
    await m.escribe(0x0C, periodo)
    for i, c in enumerate(cmps):
        await m.escribe(0x14 + 4 * i, c)
    t = Traza(dut, ["pwm_o", "irq", "s_axi_wvalid"], "21a-pwm-salidas")
    await m.escribe(0x04, 1 | presc << 8)
    altos, n = [0] * 4, 6 * (presc + 1) * (periodo + 1)
    for _ in range(10):                # el primer periodo: arranque
        await RisingEdge(dut.clk)
    captura = cocotb.start_soon(t.captura(n))
    for _ in range(n):
        await RisingEdge(dut.clk)
        await ReadOnly()
        v = int(dut.pwm_o.value)
        for i in range(4):
            altos[i] += v >> i & 1
    await captura
    pass                               # la traza es la de 21a
    await RisingEdge(dut.clk)
    for i, c in enumerate(cmps):
        assert altos[i] == round(n * modelo.ciclo_de_trabajo(c, periodo))
    sep = {b - a for a, b in zip(mon.fines, mon.fines[1:])}
    assert sep == {(presc + 1) * (periodo + 1)}, sep
    await m.escribe(0x04, 0)
    await termina(dut, mon)


@cocotb.test()
async def interrupcion_w1c(dut):
    """FIN sube al final del periodo; irq solo con IRQ_EN; escribir 0 no borra."""
    m, mon = await arranca(dut)
    await m.escribe(0x0C, 4)
    await m.escribe(0x04, 1)           # cuenta sin interrupción
    for _ in range(12):
        await RisingEdge(dut.clk)
    assert int(dut.irq.value) == 0 and int(dut.regs.estado_fin.value) == 1
    await m.escribe(0x04, 0)           # para: FIN se queda
    await m.escribe(0x04, 2)           # IRQ_EN con EN = 0: irq sube
    await RisingEdge(dut.clk)
    assert int(dut.irq.value) == 1
    await m.escribe(0x08, 0)           # escribir 0 no borra
    assert int(dut.irq.value) == 1
    await m.escribe(0x08, 1)           # escribir 1 borra
    await RisingEdge(dut.clk)
    assert int(dut.irq.value) == 0
    await termina(dut, mon)


@cocotb.test()
async def aleatoria(dut):
    """4000 transacciones al azar (semilla 21) con el núcleo contando a la vez."""
    m, mon = await arranca(dut, p=0.6, q=0.5, semilla=21)
    rng = random.Random(21)
    for _ in range(4000):
        d = rng.randrange(12) * 4
        if rng.random() < 0.55:
            dato = rng.randrange(1 << 32)
            if d == 0x0C:
                dato = rng.randrange(1, 24)        # periodos cortos: muchos FIN
            elif d == 0x04:
                dato = dato & 0xF0303 | 1 if rng.random() < 0.8 else dato
            elif d == 0x08:
                dato = rng.randrange(2)
            elif 0x14 <= d <= 0x20:
                dato = rng.randrange(28)
            await m.escribe(d, dato, rng.randrange(16) | (1 if d == 4 else 0))
        else:
            await m.lee(d)
    assert len(mon.fines) > 100, len(mon.fines)
    await termina(dut, mon)


@cocotb.test()
async def latencias(dut):
    """Ciclos de escritura y de lectura con un maestro que no espera; traza."""
    m, mon = await arranca(dut)
    t = Traza(dut, ["s_axi_awvalid", "s_axi_awready", "s_axi_wvalid",
                    "s_axi_wready", "s_axi_bvalid", "s_axi_arvalid",
                    "s_axi_arready", "s_axi_rvalid", "s_axi_rdata", "irq",
                    "pwm_o"], "21a-pwm-axil")
    captura = cocotb.start_soon(t.captura(26))
    await m.escribe(0x0C, 2)                       # PERIODO = 2
    await m.escribe(0x14, 2)                       # CMP0 = 2
    _, ce = await m.escribe(0x04, 3)               # EN e IRQ_EN
    dato, _, cl = await m.lee(0x10)                # CUENTA
    for _ in range(3):
        await RisingEdge(dut.clk)
    _, _, cl2 = await m.lee(0x08)                  # ESTADO: FIN = 1
    _, ce2 = await m.escribe(0x08, 1)              # borra FIN
    await captura
    await RisingEdge(dut.clk)          # sale de la fase de solo lectura
    pass                               # la traza es la de 21a
    guarda_json("21a-ciclos", {"escritura": ce, "lectura": cl,
                               "lectura_estado": cl2, "escritura_w1c": ce2,
                               "reloj_ns": 10})
    assert ce == modelo.CICLOS_ESCRITURA and cl == modelo.CICLOS_LECTURA
    await m.escribe(0x04, 0)
    await termina(dut, mon)


@cocotb.test()
async def polaridad(dut):
    """21-e10: POL = 0b1010 invierte los canales 1 y 3, también en reposo."""
    m, mon = await arranca(dut)
    await m.escribe(0x0C, 9)
    for i in range(4):
        await m.escribe(0x14 + 4 * i, 3)
    await m.escribe(0x04, 0xA << 16)          # EN = 0: reposo = POL
    await RisingEdge(dut.clk)
    assert int(dut.pwm_o.value) == 0b1010
    await m.escribe(0x04, 0xA << 16 | 1)
    altos = [0] * 4
    for _ in range(5):
        await RisingEdge(dut.clk)
    for _ in range(40):
        await RisingEdge(dut.clk)
        await ReadOnly()
        v = int(dut.pwm_o.value)
        for i in range(4):
            altos[i] += v >> i & 1
    await RisingEdge(dut.clk)
    assert altos == [12, 28, 12, 28], altos
    await m.escribe(0x04, 0)
    await termina(dut, mon)
