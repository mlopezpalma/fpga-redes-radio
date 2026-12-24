"""Las pruebas de 07a sobre la variante suma_ventana_cadena (ver top_prueba en fpga.yaml)."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "07a-suma-ventana" / "tb"))
from test_suma_ventana import aleatoria, escalon, extremos  # noqa: E402,F401
