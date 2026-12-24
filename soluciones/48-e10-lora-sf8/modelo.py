"""Modelo del ejercicio 43.10: el de hdl/48b-lora con SF = 8.
Uso: python modelo.py  → escribe rtl/chirp_sf8.hex."""
import importlib.util
import sys
from pathlib import Path

sys.dont_write_bytecode = True
_spec = importlib.util.spec_from_file_location(
    "modelo_48b", Path(__file__).resolve().parents[2] / "hdl" / "48b-lora" / "modelo.py")
L = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(L)
SF = 8

if __name__ == "__main__":
    c, s = L.tabla(SF)
    txt = "".join(f"{(int(a) & 0xFFFF):04x}{(int(b) & 0xFFFF):04x}\n" for a, b in zip(c, s))
    (Path(__file__).parent / "rtl" / "chirp_sf8.hex").write_text(txt)
