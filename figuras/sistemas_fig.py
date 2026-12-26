"""Figuras de los sistemas de varias IP (sistemas/SN): el diseño de bloques real de la KV260, dibujado desde lo que
exporta Vivado (evidencia/SN-sistema-bd.json, de herramientas/sistema.py --vivado con herramientas/bd_exporta.tcl)
con herramientas/bd_dibujo.py y los recursos de cada bloque tras el rutado (evidencia/SN-sistema.json).
Lo usan figuras/NN_sistema.py (un script por capítulo, para que herramientas/solapes.py NN lo pase).
Negro y grises, 300 ppp, letra ≥ 7 pt."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
from herramientas import bd_dibujo as B  # noqa: E402

REPO = Path(__file__).resolve().parents[1]
PNG = Path(__file__).resolve().parent / "png"


def recursos(clave):
    ev = json.loads((REPO / "evidencia" / f"{clave}-sistema.json").read_text(encoding="utf-8"))
    return {n.removesuffix("_RnM"): v for n, v in (ev.get("bloques") or {}).items()}


def dibuja(clave, cap, filas, sufijo="", ancho=4.9, puertos=False):
    """El camino de datos del sistema (vista de datos: sin relojes, resets ni el bus de registros, cuyo mapa da el
    texto), en filas apiladas de una a tres celdas para que quepa en el ancho de la página sin bajar la letra: cada
    fila es un dibujo de bd_dibujo.py con sus celdas, y lo que llega de otra fila entra por un puerto con el nombre
    «celda/interfaz» de donde viene. La leyenda, en la última fila."""
    import tempfile
    from PIL import Image
    import matplotlib.pyplot as plt
    bd = B.cargar(REPO / "evidencia" / f"{clave}-sistema-bd.json")
    rec = recursos(clave)
    png = PNG / f"{cap}-sistema{sufijo}.png"
    with tempfile.TemporaryDirectory() as t:
        imgs = []
        for k, celdas in enumerate(filas):
            ruta = Path(t) / f"{cap}-sistema{sufijo}-fila{k}.png"
            f = B.dibujar(bd, ruta, vista="datos", celdas=celdas, recursos=rec, ancho_max=ancho, exteriores="entradas",
                          puertos=puertos, leyenda=k == len(filas) - 1)
            plt.close(f)
            imgs.append(Image.open(ruta).convert("RGB"))
        hueco = 24
        w = max(i.size[0] for i in imgs)
        h = sum(i.size[1] for i in imgs) + hueco * (len(imgs) - 1)
        lienzo = Image.new("RGB", (w, h), "white")
        y = 0
        for i in imgs:
            lienzo.paste(i, ((w - i.size[0]) // 2, y))
            y += i.size[1] + hueco
        lienzo.save(png, dpi=(300, 300))
    return png
