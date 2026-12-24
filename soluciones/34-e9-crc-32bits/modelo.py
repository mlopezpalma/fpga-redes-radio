"""Modelo del ejercicio 9: el de hdl/34c-crc con D = 32 (palabras de 4 bytes, el byte 0 abajo)."""
import importlib.util
from pathlib import Path

_r = Path(__file__).resolve().parents[2] / "hdl" / "34c-crc" / "modelo.py"
_s = importlib.util.spec_from_file_location("modelo_34c", _r)
base = importlib.util.module_from_spec(_s)
_s.loader.exec_module(base)
P = base.CRC32


def palabras(datos):
    """Bytes (múltiplo de 4) a palabras de 32 bits, el primer byte en los bits bajos."""
    return [int.from_bytes(bytes(datos[k:k + 4]), "little") for k in range(0, len(datos), 4)]


def paso(s, w):
    return base.paso(s, w, 32, **P)
