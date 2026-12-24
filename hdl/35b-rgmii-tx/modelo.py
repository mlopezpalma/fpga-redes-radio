"""Modelo de 35b-rgmii-tx: cada byte GMII se parte en dos nibbles, el bajo en la subida de TXC y el alto
en la bajada; TX_CTL vale TX_EN en la subida y TX_EN xor TX_ER en la bajada. La trama es la de 35a-udp."""
import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location("modelo_35a", Path(__file__).resolve().parent.parent
                                               / "35a-udp" / "modelo.py")
UDP = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(UDP)

LATENCIA = UDP.LATENCIA + 1   # un registro más que 35a


def rgmii(byte: int, tx_en: int, tx_er: int = 0):
    """(d_sub, d_baj, ctl_sub, ctl_baj) de un byte GMII."""
    return byte & 0xF, byte >> 4, tx_en, tx_en ^ tx_er


def nibbles(trama: bytes) -> list[int]:
    """La secuencia de nibbles que ve el PHY en TXD[3:0], flanco a flanco."""
    return [n for b in trama for n in (b & 0xF, b >> 4)]
