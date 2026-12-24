"""Modelo de la solución 35-e9: la trama de 35a-udp con la suma de UDP de RFC 768 (pseudocabecera incluida)."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location(
    "modelo_35a", Path(__file__).resolve().parents[2] / "hdl" / "35a-udp" / "modelo.py")
U = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(U)


def suma_udp(carga: bytes, ident=0) -> int:
    """Suma de UDP: pseudocabecera, cabecera UDP con la suma a cero y carga (con un cero si es impar)."""
    n = len(carga)
    pseudo = U.IP_SRC.to_bytes(4, "big") + U.IP_DST.to_bytes(4, "big") + bytes([0, 17]) + (8 + n).to_bytes(2, "big")
    udp = U.PUERTO_SRC.to_bytes(2, "big") + U.PUERTO_DST.to_bytes(2, "big") + (8 + n).to_bytes(2, "big") + bytes(2)
    d = pseudo + udp + carga + (b"\0" if n % 2 else b"")
    s = (~U.pliega(sum((d[i] << 8) | d[i + 1] for i in range(0, len(d), 2)))) & 0xFFFF
    return s or 0xFFFF            # un cero calculado se transmite como 0xFFFF


def trama(carga: bytes, ident: int) -> bytes:
    cab = bytearray(U.cabecera(ident, len(carga)))
    cab[40:42] = suma_udp(carga).to_bytes(2, "big")
    cuerpo = bytes(cab) + bytes(carga)
    return U.PREAMBULO + cuerpo + U.fcs(cuerpo)
