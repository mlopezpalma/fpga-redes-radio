"""Modelo de referencia de 41a-estereo-sad: disparidad por SAD 3x3 en flujo, bit a bit igual que rtl/.

Convenios de la interfaz (los mismos del HDL):
  - en cada ciclo con val_e = 1 entran el píxel izquierdo y el derecho de la misma posición (y, x), en orden de
    barrido; sof_e = 1 marca el primero de la imagen;
  - la salida que corresponde a la entrada (y, x) es la disparidad de la ventana 3x3 centrada en (y - 1, x - 1):
        SAD_d = suma de |L[y-2+r][x-2+c] - R[y-2+r][x-2+c-d]|,  r, c = 0, 1, 2;  d = 0 .. D-1
    disp = el d de menor SAD (el menor d si hay empate) y sad = esa SAD mínima;
  - dentro = 1 si todas las ventanas caen en la imagen: y >= 2 y x >= D + 1. Fuera, disp = 0 y sad = 0.

La escena de prueba es sintética (estereograma de puntos aleatorios, como los de Julesz): una textura de ruido
suavizado, un fondo con disparidad 3, una rampa de 5 a 9, un disco de 8 y una caja de 12; la imagen derecha se
obtiene desplazando cada píxel izquierdo su disparidad (gana el más cercano) y rellenando las zonas tapadas con
textura nueva. Todo en enteros y con semilla fija: la verdad del terreno (gt) se conoce exactamente.
"""
import numpy as np

LAT = 10          # ciclos de val_e a val_s con D = 16: 2 de la ventana, 3 de cálculo, log2 D del árbol, 1 de salida


def latencia(d=16):
    return 6 + int(np.log2(d))


def textura(alto, ancho, rng, suave=2):
    """Ruido uniforme de 0 a 255 suavizado con una caja de (2 suave + 1)^2 píxeles: enteros de 8 bits."""
    t = rng.integers(0, 256, (alto + 2 * suave, ancho + 2 * suave)).astype(np.int64)
    k = 2 * suave + 1
    c = np.cumsum(np.cumsum(np.pad(t, ((1, 0), (1, 0))), 0), 1)
    s = c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]
    s = s // (k * k)
    # se estira el contraste del ruido suavizado a todo el margen de 8 bits
    lo, hi = np.percentile(s, 1), np.percentile(s, 99)
    return np.clip((s - lo) * 255 // max(hi - lo, 1), 0, 255).astype(np.int64)


def disparidad_escena(alto=120, ancho=160):
    """Mapa de disparidad verdadero (enteros) de la escena: fondo, rampa, disco y caja."""
    y, x = np.mgrid[0:alto, 0:ancho]
    gt = np.full((alto, ancho), 3, dtype=np.int64)                            # fondo lejano
    rampa = (x >= 20) & (x < 70) & (y >= 15) & (y < 105)
    gt[rampa] = 5 + (4 * (y[rampa] - 15)) // 90                               # suelo inclinado: 5 a 8
    disco = (x - 105) ** 2 + (y - 40) ** 2 < 22 ** 2
    gt[disco] = 8
    caja = (x >= 95) & (x < 140) & (y >= 70) & (y < 110)
    gt[caja] = 12                                                              # lo más cercano
    return gt


def escena(alto=120, ancho=160, sigma=0.0, semilla=36):
    """(L, R, gt): par estéreo rectificado sintético con ruido gaussiano de desviación sigma (niveles de gris)."""
    rng = np.random.default_rng(semilla)
    gt = disparidad_escena(alto, ancho)
    izq = textura(alto, ancho, rng)
    der = textura(alto, ancho, rng)                 # relleno de lo que solo ve la cámara derecha
    prof = np.full((alto, ancho), -1, dtype=np.int64)
    for y in range(alto):
        for x in range(ancho):
            xr = x - gt[y, x]
            if 0 <= xr < ancho and gt[y, x] > prof[y, xr]:   # gana el punto más cercano (mayor disparidad)
                der[y, xr] = izq[y, x]
                prof[y, xr] = gt[y, x]
    if sigma > 0:
        izq = np.clip(np.rint(izq + rng.normal(0, sigma, izq.shape)), 0, 255).astype(np.int64)
        der = np.clip(np.rint(der + rng.normal(0, sigma, der.shape)), 0, 255).astype(np.int64)
    return izq, der, gt


def costes(izq, der, d_max=16, w=3):
    """SAD_d de la ventana w x w que termina en (y, x) (esquina inferior derecha), para d = 0 .. d_max - 1.
    Devuelve un array (d_max, alto, ancho); las posiciones sin ventana completa valen -1."""
    izq, der = np.asarray(izq, np.int64), np.asarray(der, np.int64)
    alto, ancho = izq.shape
    c = np.full((d_max, alto, ancho), -1, dtype=np.int64)
    for d in range(d_max):
        ad = np.zeros((alto, ancho), np.int64)
        ad[:, d:] = np.abs(izq[:, d:] - der[:, :ancho - d])
        s = np.cumsum(np.cumsum(np.pad(ad, ((1, 0), (1, 0))), 0), 1)
        caja = s[w:, w:] - s[:-w, w:] - s[w:, :-w] + s[:-w, :-w]          # ventana que termina en (y, x)
        c[d, w - 1:, w - 1:] = caja
        c[d, :, :d + w - 1] = -1                                             # la ventana derecha se sale
    return c


def estereo(izq, der, d_max=16):
    """Salida de estereo_sad para cada píxel de entrada, en orden de barrido: (dentro, disp, sad)."""
    c = costes(izq, der, d_max, 3)
    alto, ancho = c.shape[1:]
    disp = np.argmin(np.where(c < 0, 1 << 30, c), axis=0)     # argmin da el primer mínimo: el menor d
    sad = np.take_along_axis(c, disp[None], 0)[0]
    y, x = np.mgrid[0:alto, 0:ancho]
    dentro = (y >= 2) & (x >= d_max + 1)
    out = []
    for yy in range(alto):
        for xx in range(ancho):
            if dentro[yy, xx]:
                out.append((1, int(disp[yy, xx]), int(sad[yy, xx])))
            else:
                out.append((0, 0, 0))
    return out


def mapa(izq, der, d_max=16, w=3):
    """Mapa de disparidad por SAD w x w centrado (para las figuras y los cálculos); -1 donde no hay ventana."""
    c = costes(izq, der, d_max, w)
    alto, ancho = c.shape[1:]
    disp = np.argmin(np.where(c < 0, 1 << 30, c), axis=0)
    valido = np.all(c >= 0, axis=0)
    m = np.full((alto, ancho), -1, np.int64)
    h = w // 2
    m[:alto - h, :ancho - h] = np.where(valido, disp, -1)[h:, h:]       # de la esquina al centro de la ventana
    return m
