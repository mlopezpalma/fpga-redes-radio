"""Modelo de referencia del modulador OFDM de 48a (bit a bit igual que rtl/ofdm_tx.v y rtl/ofdm_tx.vhd).

Símbolo OFDM de N = 64 subportadoras con la disposición de 802.11a:
  - nulas: k = 0 (continua) y k = 27…37 (bandas de guarda); pilotos: k = 7, 21, 43, 57 (±21 y ±7),
    reales, de valor AP con los signos (+, +, +, −) de −21, −7, 7 y 21;
  - las 48 restantes llevan un dato QPSK con Gray: el bit 1 da I y el bit 0 da Q, 0 → +A, 1 → −A.
El espectro pasa por la IFFT de 64 puntos de 28a (hdl/28a-fft, modelo.fft con inversa=True: (1/N)·Σ X·W^-nk)
y cada símbolo sale precedido de su prefijo cíclico: las CP = 16 últimas muestras, y después las 64.
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
_spec = importlib.util.spec_from_file_location(
    "modelo_28a", Path(__file__).resolve().parents[1] / "28a-fft" / "modelo.py")
FFT = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(FFT)

N = 64           # subportadoras (puntos de la IFFT)
CP = 16          # muestras del prefijo cíclico
A = 16384        # amplitud de I y Q de cada dato QPSK
AP = 23170       # amplitud de los pilotos: A·√2 redondeado, la misma potencia que un dato
PILOTOS = {7: 1, 21: -1, 43: 1, 57: 1}
NULAS = [0] + list(range(27, 38))
DATOS = [k for k in range(N) if k not in PILOTOS and k not in NULAS]   # 48 subportadoras


def tipo(k):
    return "nula" if k in NULAS else "piloto" if k in PILOTOS else "dato"


def espectro(simbolos):
    """48 símbolos QPSK (enteros 0…3) → (X_re, X_im) de 64 enteros, en el orden natural de la IFFT."""
    assert len(simbolos) == len(DATOS)
    xr, xi = np.zeros(N, dtype=np.int64), np.zeros(N, dtype=np.int64)
    for k, s in zip(DATOS, simbolos):
        xr[k] = -A if (s >> 1) & 1 else A
        xi[k] = -A if s & 1 else A
    for k, p in PILOTOS.items():
        xr[k] = p * AP
    return xr, xi


def simbolo(simbolos):
    """Un símbolo OFDM: (re, im) de CP + N enteros, bit a bit como el hardware."""
    yr, yi = FFT.fft(*espectro(simbolos), N=N, W=16, inversa=True)
    return np.concatenate([yr[-CP:], yr]), np.concatenate([yi[-CP:], yi])


def ofdm(datos):
    """Lista de símbolos QPSK (múltiplo de 48) → (re, im) de toda la salida."""
    assert len(datos) % len(DATOS) == 0
    partes = [simbolo(datos[i:i + len(DATOS)]) for i in range(0, len(datos), len(DATOS))]
    return np.concatenate([p[0] for p in partes]), np.concatenate([p[1] for p in partes])


# ---------------------------------------------------------------- receptor ideal (coma flotante, para el banco)
def recibe(y, h=None):
    """Quita el prefijo, hace la FFT y ecualiza con una toma por subportadora.
    y: muestras complejas (múltiplo de N + CP). h: respuesta del canal, conocida (None: sin ecualizar).
    Devuelve los símbolos QPSK decididos."""
    y = np.asarray(y, dtype=complex).reshape(-1, N + CP)[:, CP:]
    Y = np.fft.fft(y, axis=1)                # la IFFT ya dividió entre N: Y_k = H_k·X_k
    if h is None:
        H = np.ones(N, dtype=complex)
    else:
        H = np.fft.fft(np.asarray(h, dtype=complex), N)
    Xe = Y / H
    out = []
    for fila in Xe:
        for k in DATOS:
            out.append((2 if fila[k].real < 0 else 0) | (1 if fila[k].imag < 0 else 0))
    return out


if __name__ == "__main__":
    print(len(DATOS), "subportadoras de datos;", "pilotos", sorted(PILOTOS), "; nulas", NULAS)
