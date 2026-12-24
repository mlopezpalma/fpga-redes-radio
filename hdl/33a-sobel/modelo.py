"""Modelo de referencia de la ventana 3×3 y del filtro de Sobel (bit a bit igual que rtl/*.v y rtl/*.vhd).

La imagen de prueba, tb/camara_160x120.pgm, es la foto «camera» de scikit-image (Lav Varshney, dominio público
CC0; skimage/data/camera.png de la versión 0.22.0): recorte de las filas 64 a 447 y reducción a 160 × 120 por
promedio de cajas (PIL, Image.BOX).

Convenios de la interfaz (los mismos del HDL):
  - un píxel entra en cada ciclo con val_e = 1; sof_e = 1 marca el primero de la imagen (fila 0, columna 0);
  - la ventana que sale con el píxel (fila y, columna x) tiene la fila r = 0 en la línea y − 2 y la columna c = 0
    en x − 2: w[3r + c] = img[y − 2 + r][x − 2 + c]; su centro es el píxel (y − 1, x − 1);
  - dentro = 1 si la ventana cae entera en la imagen (y ≥ 2 y x ≥ 2); si no, su contenido no está definido.
"""
from pathlib import Path

LAT_VENTANA = 2   # ciclos de val_e a val_s en ventana3x3
LAT_SOBEL = 4     # ciclos de val_e a val_s en sobel


def lee_pgm(ruta=Path(__file__).parent / "tb" / "camara_160x120.pgm"):
    """Imagen PGM binaria (P5, 8 bits) como lista de filas de enteros."""
    datos = Path(ruta).read_bytes()
    campos, pos = [], 0
    while len(campos) < 4:                      # «P5», ancho, alto, máximo
        while datos[pos:pos + 1].isspace():
            pos += 1
        ini = pos
        while not datos[pos:pos + 1].isspace():
            pos += 1
        campos.append(datos[ini:pos])
    ancho, alto = int(campos[1]), int(campos[2])
    pix = datos[pos + 1:pos + 1 + ancho * alto]
    return [list(pix[y * ancho:(y + 1) * ancho]) for y in range(alto)]


def ventanas(img):
    """Para cada píxel de la imagen, en orden de barrido: (dentro, w[0..8]); w es None fuera de la imagen."""
    alto, ancho = len(img), len(img[0])
    out = []
    for y in range(alto):
        for x in range(ancho):
            if y >= 2 and x >= 2:
                out.append((1, [img[y - 2 + r][x - 2 + c] for r in range(3) for c in range(3)]))
            else:
                out.append((0, None))
    return out


def sobel_ventana(w, bpp=8):
    """Gradiente de Sobel de una ventana: |Gx| + |Gy| saturado a bpp bits."""
    gx = (w[2] + 2 * w[5] + w[8]) - (w[0] + 2 * w[3] + w[6])
    gy = (w[6] + 2 * w[7] + w[8]) - (w[0] + 2 * w[1] + w[2])
    return min(abs(gx) + abs(gy), (1 << bpp) - 1)


def sobel(img, bpp=8):
    """Salida de sobel.v para cada píxel de entrada, en orden de barrido (0 si la ventana no está dentro)."""
    return [sobel_ventana(w, bpp) if d else 0 for d, w in ventanas(img)]


def gradientes(img):
    """(gx, gy) sin saturar en cada ventana completa: para las figuras y los cálculos."""
    return [((w[2] + 2 * w[5] + w[8]) - (w[0] + 2 * w[3] + w[6]),
             (w[6] + 2 * w[7] + w[8]) - (w[0] + 2 * w[1] + w[2])) for d, w in ventanas(img) if d]
