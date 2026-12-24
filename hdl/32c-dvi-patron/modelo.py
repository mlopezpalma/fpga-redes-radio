"""Modelo de 32c: temporización (modelo de 32a), patrón y codificación TMDS
(modelo de 32b), ciclo a ciclo como rtl/dvi_patron.v."""
import importlib.util
from pathlib import Path

HDL = Path(__file__).resolve().parents[1]


def _carga(diseno):
    spec = importlib.util.spec_from_file_location(f"m_{diseno.replace('-', '_')}", HDL / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


VGA = _carga("32a-vga-timing")
TMDS = _carga("32b-tmds")


def color(sel, x, y, H_ACT, V_ACT):
    """(r, g, b) del patrón sel en el píxel (x, y), como rtl/patron.v."""
    if sel == 0:
        barra = max([k for k in range(8) if x >= (k * H_ACT) // 8])
        r, g, b = (barra >> 1) & 1, (barra >> 2) & 1, barra & 1
        return tuple(0 if bit else 255 for bit in (r, g, b))
    if sel == 1:
        return x & 255, y & 255, (x ^ y) & 255
    if sel == 2:
        return (255,) * 3 if ((x >> 5) ^ (y >> 5)) & 1 else (0,) * 3
    raya = x in (0, H_ACT - 1) or y in (0, V_ACT - 1) or x % 32 == 0 or y % 32 == 0
    return (255,) * 3 if raya else (0,) * 3


def salidas(n, sel, **p):
    """Los n primeros (tmds0, tmds1, tmds2) tras soltar el reset."""
    t = VGA.salidas(n, **p)
    reposo = (0, 1 - p.get("H_POL", 0), 1 - p.get("V_POL", 0), (0, 0, 0))
    etapa = [reposo]                                     # salida del registro del patrón
    for hs, vs, de, x, y in t[:-1]:
        etapa.append((de, hs, vs, color(sel, x, y, p["H_ACT"], p["V_ACT"])))
    canales = []
    for i in range(3):                                   # 0 azul, 1 verde, 2 rojo
        ent = [(de, (vs << 1 | hs) if i == 0 else 0, rgb[2 - i]) for de, hs, vs, rgb in etapa]
        q, _ = TMDS.secuencia(ent[:n - TMDS.LATENCIA])
        canales.append([TMDS.control(0)] * TMDS.LATENCIA + q)
    return list(zip(*canales))


def imagen(palabras, H_ACT, V_ACT, V_POL=0):
    """Decodifica (tmds0, tmds1, tmds2) como un monitor: tras el primer flanco activo
    de vsync (en los caracteres de control del canal 0), cada racha de datos es una línea."""
    dec = [tuple(TMDS.decodifica(q) for q in trio) for trio in palabras]
    previo, inicio = None, len(dec)
    for k, (d0, _, _) in enumerate(dec):
        if d0[0] == "c":
            vs = d0[1] >> 1
            if previo is not None and vs == V_POL and previo != V_POL:
                inicio = k
                break
            previo = vs
    filas, fila = [], []
    for d0, d1, d2 in dec[inicio:]:
        if d0[0] == "d":
            fila.append((d2[1], d1[1], d0[1]))
        elif fila:
            filas.append(fila)
            fila = []
        if len(filas) == V_ACT:
            break
    return filas
