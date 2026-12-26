"""Modelo de S5: la UART de 34a (emisor y receptor en lazo, ciclo a ciclo) y el CRC-32 de 34c."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "comun"))
import modelos  # noqa: E402

UART = modelos.carga("34a-uart")
CRC = modelos.carga("34c-crc")


def mensaje(datos):
    """Los datos seguidos de su CRC-32 (el byte menos significativo primero, como Ethernet y zlib)."""
    c = CRC.crc_mensaje(datos, **CRC.CRC32)
    return list(datos) + [(c >> (8 * k)) & 0xFF for k in range(4)]


def recibidos(tx, f_clk, baud):
    """Lo que entrega el receptor de 34a con su línea unida a la del emisor (el modelo ciclo a ciclo de 34a)."""
    inc = UART.incremento(f_clk, baud, UART.OS, UART.ACC)
    n = 12 * 10 * (UART.OS * 2) * (len(tx) + 2)
    txd, _, _ = UART.simula(n, tx=tx, inc=inc)
    _, _, rec = UART.simula(n, rxd=[1] + txd[:-1], inc=inc)
    return [b for _, b in rec]


def crc_recibido(tx, f_clk, baud):
    """CRC (con XOROUT) de lo recibido: lo que debe valer el registro CRC de 34c al final."""
    return CRC.crc_mensaje(recibidos(tx, f_clk, baud), **CRC.CRC32)
