"""Captura IQ de 1090 MHz con la ADALM-PLUTO y la pasa por el modelo de 50a y por decodifica.py.

Comprobar en la placa (ver MEDIDAS.md): no se ha ejecutado con una Pluto real. Necesita pyadi-iio
(pip install pyadi-iio) y libiio. Solo recibe: no transmite nada.

Uso: python captura_pluto.py [ip:192.168.2.1] [segundos]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import modelo  # noqa: E402
from decodifica import decodifica  # noqa: E402


def captura(uri="ip:192.168.2.1", segundos=2.0, fs=2_000_000):
    import adi
    sdr = adi.Pluto(uri)
    sdr.rx_lo = 1_090_000_000
    sdr.sample_rate = fs
    sdr.rx_rf_bandwidth = fs
    sdr.gain_control_mode_chan0 = "manual"
    sdr.rx_hardwaregain_chan0 = 60           # dB; bajar si hay saturación (|I| o |Q| cerca de 2047)
    sdr.rx_buffer_size = 1 << 20
    bloques = [sdr.rx() for _ in range(int(np.ceil(segundos * fs / sdr.rx_buffer_size)))]
    x = np.concatenate(bloques)
    lim = (1 << (modelo.W - 1)) - 1          # el AD9363 da 12 bits: caben tal cual
    return (np.clip(np.round(x.real), -lim, lim).astype(int),
            np.clip(np.round(x.imag), -lim, lim).astype(int))


if __name__ == "__main__":
    uri = sys.argv[1] if len(sys.argv) > 1 else "ip:192.168.2.1"
    seg = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
    i, q = captura(uri, seg)
    ruido = np.median(modelo.magnitudes(i, q))
    umbral = int(4 * 4 * ruido)              # cuatro pulsos, cuatro veces el ruido típico
    r = modelo.recibe_vec(i, q, umbral=umbral)
    buenos = [f"{m >> (0 if lg else 56):0{28 if lg else 14}X}" for _, m, lg, s in r if s == 0]
    print(f"{len(i)} muestras, ruido mediano {ruido:.0f}, umbral {umbral}: {len(r)} mensajes, {len(buenos)} buenos")
    for icao, a in decodifica(buenos)[1].items():
        print(icao, a["indicativo"], a["altitud"], a["pos"][-1] if a["pos"] else "")
