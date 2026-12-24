"""Ejercicio 10: 32a con 800 x 600 a 60 Hz de VESA DMT (40 MHz, pulsos positivos).
Reutiliza el banco de hdl/32a-vga-timing: dos cuadros comparados con el modelo."""
import importlib.util
import sys
from pathlib import Path

import cocotb

TB = Path(__file__).resolve().parents[3] / "hdl" / "32a-vga-timing" / "tb"
sys.path.insert(0, str(TB.parent))
_spec = importlib.util.spec_from_file_location("banco_32a", TB / "test_vga_timing.py")
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)


@cocotb.test()
async def cuadro_svga(dut):
    assert (int(dut.H_ACT.value), int(dut.V_ACT.value), int(dut.H_POL.value)) == (800, 600, 1)
    await B.cuadro(dut)
