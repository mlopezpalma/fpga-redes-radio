"""Registro de señales de una simulación cocotb para dibujar diagramas de tiempos (figuras/ondas.py).

Uso en un banco:
    from traza import Traza
    t = Traza(dut, ["rst", "fcw", "seno:s", "coseno:s"], "43a-nco-arranque")   # «:s» = con signo
    await t.captura(200)       # muestrea en cada flanco de subida de dut.clk
    t.guarda()                 # evidencia/trazas/43a-nco-arranque.json (solo con Icarus, para no duplicar)
"""
import json
import os
from pathlib import Path

from cocotb.triggers import ReadOnly, RisingEdge

TRAZAS = Path(__file__).resolve().parents[1] / "evidencia" / "trazas"


class Traza:
    def __init__(self, dut, senales, nombre, reloj="clk"):
        self.dut, self.nombre, self.reloj = dut, nombre, getattr(dut, reloj)
        self.senales = [(s.split(":")[0], s.endswith(":s")) for s in senales]
        self.datos = {n: [] for n, _ in self.senales}

    def muestra(self):
        for n, con_signo in self.senales:
            v = getattr(self.dut, n).value
            try:
                if not hasattr(v, "to_unsigned"):   # señal de un bit: cocotb 2 da un Logic, no un LogicArray
                    self.datos[n].append(int(v))
                else:
                    self.datos[n].append(v.to_signed() if con_signo else v.to_unsigned())
            except ValueError:   # X o Z
                self.datos[n].append(None)

    async def captura(self, ciclos):
        for _ in range(ciclos):
            await RisingEdge(self.reloj)
            await ReadOnly()
            self.muestra()

    def guarda(self):
        if os.environ.get("BANCO_SIM", "icarus") != "icarus":
            return
        TRAZAS.mkdir(parents=True, exist_ok=True)
        anchos = {n: len(v) if hasattr(v := getattr(self.dut, n).value, "__len__") else 1 for n, _ in self.senales}
        (TRAZAS / f"{self.nombre}.json").write_text(json.dumps(
            {"senales": [n for n, _ in self.senales], "con_signo": {n: s for n, s in self.senales},
             "anchos": anchos, "datos": self.datos}, ensure_ascii=False) + "\n", encoding="utf-8")
