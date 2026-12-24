"""Figuras grandes del capítulo 22: el registrador de la KV260 paso a paso, dibujado desde lo que exporta Vivado
(evidencia/bd/22a-pasoK.json, de herramientas/bd_exporta.tcl) con herramientas/bd_dibujo.py; el diseño final en dos
vistas (bus de registros, y camino de datos e interrupciones) con los recursos tras el rutado; el árbol de reloj y
reset; el diagrama de tiempos de una conversión desde la traza del banco; y los recursos por bloque.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/22-<nombre>.png.
Uso: python figuras/22_figuras.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
from herramientas import bd_dibujo as B  # noqa: E402
import numpy as np  # noqa: E402

import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
REPO = Path(__file__).resolve().parents[1]
PNG = Path(__file__).resolve().parent / "png"
BD = REPO / "evidencia" / "bd"
FIG = {}
CONTROL = ["ps", "smc", "led", "uart", "bram_ctrl", "bram", "dma", "adc"]
DATOS = ["ps", "adc", "dma", "smc_hp", "irq"]


def figura(f):
    FIG[f.__name__] = f
    return f


def paso(k):
    return B.cargar(BD / f"22a-paso{k}.json")


def recursos():
    b = json.loads((REPO / "evidencia" / "22a-kv260.json").read_text())["bloques"]
    return {n.removesuffix("_RnM"): v for n, v in b.items()}    # Vivado renombra la jerarquía de led


@figura
def paso1_2():
    """Pasos 1 y 2: el PS solo y después con el Clocking Wizard y el reset (lo del paso 2 en negro)."""
    B.dibujar(paso(2), PNG / "22-paso1-2.png", previo=paso(1), vista="todo")


def _paso(k):
    B.dibujar(paso(k), PNG / f"22-paso{k}.png", previo=paso(k - 1), vista="datos", foco=True)


@figura
def paso3():
    _paso(3)


@figura
def paso4():
    _paso(4)


@figura
def paso5():
    _paso(5)


@figura
def paso6():
    _paso(6)


@figura
def paso7():
    _paso(7)


@figura
def final_control():
    """El bus de registros del diseño final: PS, SmartConnect y los cinco esclavos, con recursos y direcciones."""
    B.dibujar(paso(8), PNG / "22-final-control.png", vista="datos", celdas=CONTROL, recursos=recursos(),
              tabla=True, exteriores="ninguno", puertos=False)


@figura
def final_datos():
    """El camino de datos e interrupciones del diseño final, con los recursos tras el rutado."""
    B.dibujar(paso(8), PNG / "22-final-datos.png", vista="datos", celdas=DATOS, recursos=recursos(),
              exteriores="ninguno", puertos=False)


@figura
def relojes():
    """Reloj y reset del diseño final, partido en dos figuras: la generación (PS, Clocking Wizard y reset) y el reparto
    a los demás bloques (22-relojes-1.png y 22-relojes-2.png)."""
    for f in PNG.glob("22-relojes-*.png"):
        f.unlink()
    B.dibujar_partido(paso(8), PNG / "22-relojes.png", vista="relojes", ancho_max=4.9,
                      grupos=[["smc", "led", "uart", "bram_ctrl"], ["adc", "dma", "smc_hp"]])


@figura
def ondas_conversion():
    """Una conversión del ADC con DIVISOR = 2 y la muestra que sale por M_AXIS, desde la traza del banco."""
    ondas.dibujar("22a-conversion", PNG / "22-ondas-conversion.png",
                  [("adc_cs_n", "bit"), ("adc_sclk", "bit"), ("adc_sdo", "bit"), ("m_axis_tvalid", "bit"),
                   ("m_axis_tready", "bit"), ("m_axis_tdata", "bus"), ("m_axis_tlast", "bit")],
                  desde=0, hasta=80, ancho_in=5.3)


@figura
def recursos_bloques():
    """LUT y biestables de cada bloque tras el rutado (report_utilization -hierarchical)."""
    b = recursos()
    orden = sorted(b, key=lambda n: -b[n]["lut"])
    orden = [n for n in orden if b[n]["lut"] or b[n]["ff"]]
    fig, a = plt.subplots(figsize=(5.2, 2.2))
    x = np.arange(len(orden))
    a.bar(x - 0.2, [b[n]["lut"] for n in orden], 0.4, color="0.3", label="LUT")
    a.bar(x + 0.2, [b[n]["ff"] for n in orden], 0.4, color="0.75", ec="k", lw=0.4, label="biestables")
    a.set_xticks(x, orden, rotation=30, ha="right")
    a.set_ylabel("recursos tras el rutado")
    a.legend(loc="upper right")
    a.spines[["top", "right"]].set_visible(False)
    fig.tight_layout(pad=0.3)
    fig.savefig(PNG / "22-recursos.png", dpi=300)
    plt.close(fig)


if __name__ == "__main__":
    for n in sys.argv[1:] or FIG:
        FIG[n]()
        print("png/22-" + n.replace("_", "-") + ".png")
