"""Modelo del ejercicio 36.10: disparidad con la transformada census 3x3 en flujo, bit a bit igual que rtl/.

El código census del píxel central de la ventana que termina en (y, x) tiene el bit n = 1 si el vecino n es menor
que el centro (vecinos en orden de barrido, sin el centro). La salida de la entrada (y, x) compara el código
izquierdo de esa ventana con el derecho de la ventana que termina en (y, x - d); dentro: y >= 2 y x >= D + 1.
"""
import importlib.util
from pathlib import Path

import numpy as np

_spec = importlib.util.spec_from_file_location(
    "modelo_41a", Path(__file__).resolve().parents[2] / "hdl" / "41a-estereo-sad" / "modelo.py")
sad = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sad)


def codigos(img):
    """Código census de la ventana que termina en (y, x); 0 donde no hay ventana."""
    img = np.asarray(img, np.int64)
    alto, ancho = img.shape
    c = np.zeros((alto, ancho), np.int64)
    centro = img[1:alto - 1, 1:ancho - 1]
    n = 0
    for r in range(3):
        for q in range(3):
            if (r, q) == (1, 1):
                continue
            v = img[r:alto - 2 + r, q:ancho - 2 + q]
            c[2:, 2:] |= (v < centro).astype(np.int64) << n
            n += 1
    return c


def estereo_census(izq, der, d_max=16):
    cl, cr = codigos(izq), codigos(der)
    alto, ancho = cl.shape
    pc = np.array([bin(k).count("1") for k in range(256)])
    out = []
    for y in range(alto):
        for x in range(ancho):
            if y >= 2 and x >= d_max + 1:
                costes = [pc[cl[y, x] ^ cr[y, x - d]] for d in range(d_max)]
                d = int(np.argmin(costes))
                out.append((1, d, int(costes[d])))
            else:
                out.append((0, 0, 0))
    return out


def mapa_census(izq, der, d_max=16):
    """Mapa centrado (como sad.mapa con w = 3) para comparar con la verdad del terreno."""
    o = estereo_census(izq, der, d_max)
    alto, ancho = np.asarray(izq).shape
    m = np.array([d if k else -1 for k, d, _ in o]).reshape(alto, ancho)
    r = np.full((alto, ancho), -1)
    r[:-1, :-1] = m[1:, 1:]
    return r
