"""Modelo de la solución 35-e10: una trama (preámbulo, SFD, cuerpo y FCS) es buena si su FCS coincide con
zlib.crc32 del cuerpo. Usa las tramas de 35a-udp."""
import importlib.util
import struct
import zlib
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_35a", Path(__file__).resolve().parents[2] / "hdl" / "35a-udp" / "modelo.py")
U = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(U)


def buena(trama: bytes) -> bool:
    k = trama.index(0xD5) + 1
    cuerpo, fcs = trama[k:-4], trama[-4:]
    return struct.pack("<I", zlib.crc32(cuerpo)) == fcs
