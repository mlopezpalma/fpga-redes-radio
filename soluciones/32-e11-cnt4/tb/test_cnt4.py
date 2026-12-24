"""Ejercicio 11: el banco de hdl/32b-tmds, sin tocarlo, sobre el diseño con cnt/2."""
import importlib.util
from pathlib import Path

import cocotb

_spec = importlib.util.spec_from_file_location(
    "banco_32b", Path(__file__).resolve().parents[3] / "hdl" / "32b-tmds" / "tb" / "test_tmds.py")
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)


@cocotb.test()
async def caracteres_de_control(dut):
    await B.caracteres_de_control.func(dut)


@cocotb.test()
async def exhaustiva(dut):
    await B.exhaustiva.func(dut)


@cocotb.test()
async def aleatoria(dut):
    await B.aleatoria.func(dut)
