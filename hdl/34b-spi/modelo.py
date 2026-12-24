"""Modelo de rtl/spi.v ciclo a ciclo, en enteros, y un esclavo SPI ideal de los cuatro modos.

El ciclo 0 es el primer flanco de reloj con rst = 0; cada lista da el valor tras el flanco c.
"""


def simula(palabras, n):
    """palabras: lista de dicts {c, dato, ultimo, cpol, cpha, div, miso}; c es el ciclo en que se ofrece
    con inicio (se mantiene hasta que entra) y miso, el byte que contesta el esclavo.
    Devuelve dict de listas por ciclo (sck, mosi, cs_n, rx_val, rx_dato)."""
    cola = list(palabras)
    ocupado, cs_n, sck, mosi, fase, fin, cuenta, e, sr_tx, sr_rx = 0, 1, 0, 0, 0, 0, 0, 0, 0, 0
    rx_dato, actual, bit_miso = 0, None, 0
    s = {k: [] for k in ("sck", "mosi", "cs_n", "rx_val", "rx_dato")}
    for c in range(n):
        rx_val = 0
        if not ocupado:
            if cola and cola[0]["c"] <= c:
                actual = p = cola.pop(0)
                ocupado, cs_n, sck, fase, fin, cuenta, e = 1, 0, p["cpol"], p["cpha"], p["ultimo"], 0, 0
                bit_miso = 0
                if not p["cpha"]:
                    mosi, sr_tx = p["dato"] >> 7, (p["dato"] << 1) & 0xFF
                else:
                    sr_tx = p["dato"]
        elif cuenta != actual["div"] - 1:
            cuenta += 1
        else:
            cuenta = 0
            if e == 16:
                ocupado, rx_dato, rx_val = 0, sr_rx, 1
                if fin:
                    cs_n = 1
            else:
                sck ^= 1
                if (e & 1) == fase:   # muestrea el bit que el esclavo ya puso
                    sr_rx = ((sr_rx << 1) | (actual["miso"] >> (7 - bit_miso)) & 1) & 0xFF
                    bit_miso += 1
                elif e != 15:
                    mosi, sr_tx = sr_tx >> 7, (sr_tx << 1) & 0xFF
                e += 1
        for k, v in (("sck", sck), ("mosi", mosi), ("cs_n", cs_n), ("rx_val", rx_val), ("rx_dato", rx_dato)):
            s[k].append(v)
    return s


# tabla de los modos (Microchip, ATmega8A, tabla 23-2): (CPOL, CPHA) → flanco de muestreo
MODOS = {0: (0, 0), 1: (0, 1), 2: (1, 0), 3: (1, 1)}


def fmax_sck(t_co, t_p, t_v, t_su):
    """Frecuencia máxima de SCK (Hz) si el maestro muestrea medio periodo después del flanco de cambio."""
    return 1 / (2 * (t_co + 2 * t_p + t_v + t_su))
