"""Modelo de la cámara OV7670 en YUV 4:2:2 por su puerto DVP y de la captura de luminancia (rtl/captura.v).

Temporización de la hoja de datos (OmniVision, OV7670/OV7171, versión 1.01, 2005, figura 6): una imagen VGA dura
510 líneas de 784 tP; VSYNC sube 3 líneas, siguen 17 de borrado, 480 con HREF y 10 al final; en YUV/RGB
tP = 2 tPCLK, dos bytes por píxel. El orden de los bytes lo eligen TSLB[3] y COM13[1]; con sus valores por
defecto (0x0C y 0x99) es U Y V Y: la luminancia va en los bytes impares de cada línea.
El generador escala la imagen y los borrados para que la simulación sea corta.
"""
import random

LATENCIA = 2   # ciclos de PCLK del byte de Y en d a su píxel en pix


def camara(img, y_impar=1, borde_h=8, lineas_vs=1, lineas_antes=2, lineas_despues=1, semilla=7):
    """Ciclos de PCLK de una imagen: lista de (vsync, href, d). U y V son aleatorios."""
    rng = random.Random(semilla)
    ancho = len(img[0])
    byte_linea = 2 * ancho + borde_h
    ciclos = []
    for _ in range(lineas_vs):
        ciclos += [(1, 0, 0)] * byte_linea
    for _ in range(lineas_antes):
        ciclos += [(0, 0, 0)] * byte_linea
    for fila in img:
        for x, y in enumerate(fila):
            croma = rng.randrange(256)
            par = (croma, y) if y_impar else (y, croma)
            ciclos += [(0, 1, par[0]), (0, 1, par[1])]
        ciclos += [(0, 0, 0)] * borde_h
    for _ in range(lineas_despues):
        ciclos += [(0, 0, 0)] * byte_linea
    return ciclos


def captura(ciclos, y_impar=1):
    """Salida de captura.v ciclo a ciclo: (val, sof, pix) tras LATENCIA ciclos."""
    vs = hr = d = 0          # registros de entrada
    fase, nuevo = 0, 0
    val = sof = pix = 0
    out = []
    for c in ciclos:
        # flanco: los registros de salida usan los de entrada del ciclo anterior
        y_ok = hr and fase == y_impar
        n_val, n_sof, n_pix = int(y_ok), int(y_ok and nuevo), d if y_ok else pix
        n_nuevo = 1 if vs else (0 if y_ok else nuevo)
        n_fase = (1 - fase) if hr else 0
        vs, hr, d = c
        val, sof, pix, nuevo, fase = n_val, n_sof, n_pix, n_nuevo, n_fase
        out.append((val, sof, pix))
    return out
