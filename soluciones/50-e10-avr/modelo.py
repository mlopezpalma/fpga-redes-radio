"""Modelo del formateador de rtl/avr.v: cada mensaje sale como texto «*8D4840D6202CC371C32CE0576098;» y un
salto de línea, en bytes ASCII, listos para la UART de hdl/34a-uart y para pc/decodifica.py."""


def texto(msg, largo):
    h = f"{msg:028X}" if largo else f"{msg >> 56:014X}"
    return list(b"*" + h.encode() + b";\n")
