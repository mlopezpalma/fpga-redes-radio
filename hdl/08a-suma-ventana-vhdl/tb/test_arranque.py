"""Traza desde el encendido con Icarus (SystemVerilog) y con GHDL (VHDL): el mismo estímulo que la
de 07a, con el texto crudo de cada señal (X, U) tal como lo ve cocotb. Va sola para empezar en t = 0."""
import json
import os
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "07a-suma-ventana" / "tb"))
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "herramientas"))
from test_suma_ventana import compara  # noqa: E402
from traza import TRAZAS, Traza  # noqa: E402


class TrazaDos(Traza):
    """Guarda la traza de cada simulador por separado y, de cada señal, el texto crudo (con X y U)."""
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.crudo = {n: [] for n, _ in self.senales}

    def muestra(self):
        super().muestra()
        for n, _ in self.senales:
            self.crudo[n].append(str(getattr(self.dut, n).value))

    def guarda(self):
        sim = os.environ.get("BANCO_SIM", "icarus")
        TRAZAS.mkdir(parents=True, exist_ok=True)
        (TRAZAS / f"{self.nombre}-{sim}.json").write_text(json.dumps(
            {"senales": [n for n, _ in self.senales], "con_signo": dict(self.senales),
             "datos": self.datos, "crudo": self.crudo}, ensure_ascii=False) + "\n", encoding="utf-8")


@cocotb.test()
async def arranque_dos(dut):
    """Reset, un pulso y un escalón con un hueco sin muestra."""
    t = TrazaDos(dut, ["rst", "ent_val", "x:s", "sal_val", "y:s"], "08a-arranque")
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    captura = cocotb.start_soon(t.captura(24))
    ent = [(1, 0), (1, 50), (1, 0), (0, 0), (1, 0)] + [(1, 10)] * 10
    await compara(dut, ent, reloj=False)
    await captura
    t.guarda()
