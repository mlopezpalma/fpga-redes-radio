"""Piezas del banco de 24a-sdram: la SDRAM modelada (modelo.Sdram) conectada a las patillas, un emisor de
peticiones y un receptor que compara cada lectura con la memoria de referencia."""
import json
import os
import random
from collections import deque
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ReadOnly, RisingEdge

import modelo

EVIDENCIA = Path(__file__).resolve().parents[3] / "evidencia"


def entero(s):
    return int(s.value)


class Banco:
    def __init__(self, dut, semilla=23):
        self.dut = dut
        self.cl = modelo.PARAMETROS_100["CL"]
        self.sd = modelo.Sdram()
        self.ciclo = 0
        self.ref = {}                         # memoria de referencia del lado del usuario
        self.esperadas = deque()
        self.lecturas = 0
        self.t_ultima = None
        self.rng = random.Random(semilla)
        self.error = None

    async def arranca(self):
        d = self.dut
        cocotb.start_soon(Clock(d.clk, 10, unit="ns").start())
        d.rst.value = 1
        d.pet_val.value = 0
        d.pet_esc.value = 0
        d.pet_dir.value = 0
        d.pet_dato.value = 0
        d.pet_mas.value = 0
        d.sd_dq_i.value = 0
        cocotb.start_soon(self._memoria())
        cocotb.start_soon(self._receptor())
        for _ in range(3):
            await RisingEdge(d.clk)
        d.rst.value = 0
        self.sd.reset(self.ciclo + 1)
        while not entero(d.iniciada):
            await RisingEdge(d.clk)
        self.comprueba()

    def comprueba(self):
        if self.error:
            raise AssertionError(self.error)

    async def _memoria(self):
        """La SDRAM: muestrea la orden registrada en cada flanco y pone el dato leído CL ciclos después."""
        d, pendientes = self.dut, {}
        while True:
            await RisingEdge(d.clk)
            await ReadOnly()
            self.ciclo += 1
            t = self.ciclo
            try:
                v = self.sd.orden(t, entero(d.sd_cs_n), entero(d.sd_ras_n), entero(d.sd_cas_n),
                                  entero(d.sd_we_n), entero(d.sd_ba), entero(d.sd_a),
                                  entero(d.sd_dq_o) if entero(d.sd_dq_oe) else 0, entero(d.sd_dqm))
            except modelo.ViolacionTiempo as e:
                self.error = self.error or str(e)
                v = None
            except ValueError:
                self.error = self.error or f"ciclo {t}: X o Z en las patillas de la SDRAM"
                v = None
            if v is not None:
                pendientes[t + self.cl] = v
            await FallingEdge(d.clk)
            # el dato de la orden del ciclo t se muestrea en el flanco t + CL + 1; fuera de él, basura
            d.sd_dq_i.value = pendientes.pop(t, self.rng.getrandbits(32))

    async def _receptor(self):
        d = self.dut
        while True:
            await RisingEdge(d.clk)
            await ReadOnly()
            if entero(d.lec_val):
                if not self.esperadas:
                    self.error = self.error or f"ciclo {self.ciclo}: lectura que nadie pidió"
                    continue
                dir_, esp = self.esperadas.popleft()
                got = entero(d.lec_dato)
                if got != esp and not self.error:
                    self.error = f"ciclo {self.ciclo}: dirección {dir_:#x}: {got:#010x} != {esp:#010x}"
                self.lecturas += 1
                self.t_ultima = self.ciclo

    async def pide(self, esc, dir_, dato=0, mas=0):
        """Una petición: espera a pet_listo y actualiza la referencia en el orden en que se aceptan."""
        d = self.dut
        d.pet_val.value = 1
        d.pet_esc.value = esc
        d.pet_dir.value = dir_
        d.pet_dato.value = dato
        d.pet_mas.value = mas
        while True:
            await ReadOnly()
            listo = entero(d.pet_listo)
            await RisingEdge(d.clk)
            if listo:
                break
        d.pet_val.value = 0
        if esc:
            self.ref[dir_] = modelo.enmascara(self.ref.get(dir_, modelo.valor_inicial(dir_)), dato, mas)
        else:
            self.esperadas.append((dir_, self.ref.get(dir_, modelo.valor_inicial(dir_))))
        return self.ciclo

    async def vacia(self, maximo=200):
        for _ in range(maximo):
            if not self.esperadas:
                break
            await RisingEdge(self.dut.clk)
        assert not self.esperadas, f"faltan {len(self.esperadas)} lecturas"
        self.comprueba()

    async def caudal(self, direcciones):
        """Lecturas seguidas, sin huecos: ciclos desde la primera aceptada hasta el último dato."""
        n0, refs0 = self.lecturas, len(self.sd.refrescos)
        t0 = None
        for a in direcciones:
            t = await self.pide(0, a)
            t0 = t if t0 is None else t0
        await self.vacia()
        n = self.lecturas - n0
        return {"palabras": n, "ciclos": self.t_ultima - t0 + 1, "refrescos": len(self.sd.refrescos) - refs0}


def guarda(nombre, datos):
    if os.environ.get("BANCO_SIM", "icarus") != "icarus":
        return
    EVIDENCIA.mkdir(exist_ok=True)
    (EVIDENCIA / f"{nombre}.json").write_text(json.dumps(datos, ensure_ascii=False, indent=1) + "\n",
                                              encoding="utf-8")
