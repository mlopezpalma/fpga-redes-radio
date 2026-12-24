"""El banco de 07a, sin tocar, sobre las dos versiones: SystemVerilog (Icarus) y VHDL-2008 (GHDL)."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "07a-suma-ventana" / "tb"))
from test_suma_ventana import aleatoria, escalon, extremos  # noqa: E402,F401
