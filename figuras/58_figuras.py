"""Figuras grandes del capítulo 58 (Vitis AI y la DPU en Kria).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Los números salen de calculos/cap58.py, del modelo
de hdl/58a-mac-doble y de su traza (evidencia/trazas/58a-mac-doble-flujo.json).
Salida: png/52-<nombre>.png.   Uso: python figuras/58_figuras.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap58 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"58-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.06",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, w=0.14, h=0.5):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.08):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7, "color": "k"})
    if texto:
        a.text((x0 + x1) / 2, (y0 + y1) / 2 + dy, texto, ha="center", va="bottom", fontsize=7)


# ---------------------------------------------------------------- flujo de Vitis AI
@figura
def flujo():
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    a.set_xlim(0, 10.8)
    a.set_ylim(0, 4.4)
    a.axis("off")
    a.text(2.6, 4.2, "En el PC (contenedor Docker de Vitis AI 3.5)", ha="center", fontsize=7, style="italic")
    a.text(8.9, 4.2, "En la KV260 (Linux en los A53)", ha="center", fontsize=7, style="italic")
    a.plot([7.05, 7.05], [0.1, 4.3], color=G1, lw=0.6, ls="--")
    caja(a, 0.1, 2.7, 1.9, 1.1, "Modelo entrenado\nPyTorch o\nTensorFlow 2\n(coma flotante)")
    caja(a, 2.6, 2.7, 1.9, 1.1, "Cuantificador\nvai_q_pytorch\ncalibración con\nimágenes reales", G2)
    caja(a, 5.0, 2.7, 1.8, 1.1, "Modelo INT8\n.xmodel\n(potencias de 2)")
    caja(a, 5.0, 0.6, 1.8, 1.1, "Compilador\nvai_c_xir\n+ arch.json", G2)
    caja(a, 2.6, 0.6, 1.9, 1.1, "arch.json\nhuella de la DPU\n(B4096, ISA1…)")
    caja(a, 7.4, 0.6, 1.6, 1.1, ".xmodel con\ninstrucciones\nde la DPU")
    caja(a, 7.4, 2.7, 1.6, 1.1, "VART / Vitis AI\nLibrary (C++\no Python)", G2)
    caja(a, 9.3, 2.7, 1.4, 1.1, "DPU en la\nlógica\nprogramable")
    caja(a, 9.3, 0.6, 1.4, 1.1, "Bitstream y\ndispositivo\n(firmware)")
    flecha(a, 2.0, 3.25, 2.6, 3.25)
    flecha(a, 4.5, 3.25, 5.0, 3.25)
    flecha(a, 5.9, 2.7, 5.9, 1.7)
    flecha(a, 4.5, 1.15, 5.0, 1.15)
    flecha(a, 6.8, 1.15, 7.4, 1.15)
    flecha(a, 8.2, 1.7, 8.2, 2.7)
    flecha(a, 9.0, 3.25, 9.3, 3.25)
    flecha(a, 10.0, 1.7, 10.0, 2.7)
    a.text(1.05, 2.45, "1. cuantificar", ha="center", fontsize=7, weight="bold")
    a.text(3.55, 0.35, "2. compilar", ha="center", fontsize=7, weight="bold")
    a.text(9.1, 2.1, "3. ejecutar", ha="center", fontsize=7, weight="bold")
    guardar(fig, "flujo")


# ---------------------------------------------------------------- la DPU por dentro
@figura
def dpu():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 10.8)
    a.set_ylim(0, 5.2)
    a.axis("off")
    caja(a, 0.1, 3.6, 2.0, 1.3, "Procesador A53\n(VART)\nescribe registros\ny arranca", G2)
    caja(a, 0.1, 0.4, 2.0, 1.6, "DDR4\npesos, imágenes,\nactivaciones e\ninstrucciones", G2)
    a.add_patch(plt.Rectangle((2.8, 0.2), 7.8, 4.8, fc="none", ec="k", lw=0.9))
    a.text(6.7, 4.75, "DPUCZDX8G (lógica programable)", ha="center", fontsize=7, weight="bold")
    caja(a, 3.0, 3.4, 2.1, 1.0, "Captura y\nplanificador de\ninstrucciones")
    caja(a, 3.0, 0.5, 2.1, 2.3, "Memoria en\nel chip\n(BRAM/URAM)\npesos, entrada\ny salida")
    # matriz de PE
    a.add_patch(plt.Rectangle((5.6, 0.5), 3.1, 3.9, fc="0.92", ec="k", lw=0.7))
    a.text(7.15, 4.15, "Motor de convolución", ha="center", fontsize=7)
    for i in range(3):
        for j in range(3):
            x, y = 5.85 + 0.95 * i, 0.75 + 1.05 * j
            a.add_patch(plt.Rectangle((x, y), 0.75, 0.85, fc="white", ec="k", lw=0.5))
            a.text(x + 0.375, y + 0.42, "ICP×\nOCP", ha="center", va="center", fontsize=7)
    a.text(7.15, 0.27, "PP bloques: un píxel cada uno", ha="center", fontsize=7)
    caja(a, 9.0, 2.5, 1.5, 1.6, "Requant.,\nReLU,\npooling,\nsuma de\nramas")
    caja(a, 9.0, 0.5, 1.5, 1.6, "Depthwise\ny otras\n(opcional)")
    flecha(a, 2.1, 4.25, 3.0, 3.9)
    a.text(2.45, 4.3, "AXI-\nLite", ha="center", va="bottom", fontsize=7)
    a.annotate("", (3.0, 1.6), (2.1, 1.2), arrowprops={"arrowstyle": "<->", "lw": 0.7})
    a.text(2.45, 1.7, "AXI", ha="center", fontsize=7)
    flecha(a, 4.05, 3.4, 4.05, 2.8)
    flecha(a, 5.1, 1.65, 5.6, 1.65)
    flecha(a, 8.7, 3.0, 9.0, 3.0)
    a.text(9.75, 4.3, "resultados →\nmemoria", ha="center", fontsize=7)
    guardar(fig, "dpu")


# ---------------------------------------------------------------- eficiencia por canales
@figura
def eficiencia():
    red = C.resnet50()
    fig, ejes = plt.subplots(1, 2, figsize=(5.4, 2.2), gridspec_kw={"width_ratios": [1.25, 1]})
    a = ejes[0]
    ci = np.arange(1, 129)
    for icp, est in ((8, "-"), (12, "--"), (16, ":")):
        a.plot(ci, ci / (np.ceil(ci / icp) * icp), color="k", ls=est, label=f"ICP = {icp}")
    a.axvline(3, color=G1, lw=0.5)
    a.text(4, 0.12, "conv1: 3\ncanales (RGB)", fontsize=7)
    a.set_xlabel("canales de entrada $C_i$")
    a.set_ylabel("aprovechamiento por canales")
    a.set_ylim(0, 1.05)
    a.legend(loc="lower right")
    b = ejes[1]
    for k, (arq, m) in enumerate((("B1024", "s"), ("B2304", "^"), ("B4096", "o"))):
        eta = [C.eficiencia(c, arq) for c in red]
        b.plot(np.arange(len(red)) + 0.25 * k - 0.25, eta, m, ms=2.4, mfc="none" if k != 2 else "k",
               mec="k", mew=0.5, ls="none", label=arq)
    b.set_xlabel("capa de ResNet-50")
    b.set_ylabel("η de la capa")
    b.set_ylim(0, 1.05)
    b.legend(loc="lower center", ncol=3, fontsize=7, handletextpad=0.2, columnspacing=0.6)
    guardar(fig, "eficiencia")


# ---------------------------------------------------------------- techo por capas
@figura
def roofline():
    red = C.resnet50()
    fig, a = plt.subplots(figsize=(5.0, 2.5))
    I = np.logspace(0, 4, 200)
    for arq, est in (("B1024", ":"), ("B2304", "--"), ("B4096", "-")):
        a.loglog(I, np.minimum(C.pico(arq), C.BETA * I) / 1e9, color="k", ls=est, lw=0.8, label=arq)
    ii = np.array([2 * C.macs(c) / C.bytes_capa(c) for c in red])
    rend = np.array([2 * C.macs(c) / C.tiempo_capa(c, "B4096") for c in red])
    a.loglog(ii, rend / 1e9, "o", ms=2.8, mfc="none", mec="k", mew=0.5, label="capas (B4096)")
    for nombre in ("conv1", "fc"):
        c = next(x for x in red if x["nombre"] == nombre)
        a.annotate(nombre, (2 * C.macs(c) / C.bytes_capa(c), 2 * C.macs(c) / C.tiempo_capa(c, "B4096") / 1e9),
                   (6, -8), textcoords="offset points", fontsize=7)
    a.set_xlabel("intensidad aritmética (op/B)")
    a.set_ylabel("rendimiento (10⁹ op/s)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "roofline", comas=False)


# ---------------------------------------------------------------- 58a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.1))
    a.set_xlim(0, 11.7)
    a.set_ylim(0, 4.2)
    a.axis("off")
    a.text(0.05, 3.0, "a", fontsize=7)
    a.text(0.05, 2.2, "w1", fontsize=7)
    a.text(0.05, 1.4, "w2", fontsize=7)
    registro(a, 0.8, 1.2, h=2.1)
    caja(a, 1.25, 1.3, 1.4, 1.3, "presumador\nw1·2¹⁸ + w2")
    caja(a, 3.0, 1.6, 1.3, 1.6, "× 27 × 8")
    registro(a, 4.5, 1.6, h=1.6)
    caja(a, 4.85, 1.4, 1.5, 2.0, "+ sp\n36 bits\n(grupos\nde 7)")
    registro(a, 6.55, 1.6, h=1.6)
    caja(a, 6.9, 2.5, 1.75, 1.1, "S1 = sp[35:18]\n+ sp[17]", fs=7)
    caja(a, 6.9, 1.0, 1.75, 1.1, "S2 = sp[17:0]", fs=7)
    caja(a, 8.95, 2.5, 0.85, 1.1, "+ t1")
    caja(a, 8.95, 1.0, 0.85, 1.1, "+ t2")
    registro(a, 9.95, 1.0, h=2.6)
    caja(a, 10.3, 1.4, 1.3, 1.8, "»desp\nredondeo\nsat. y\nReLU", fs=7)
    for x0, x1, y in ((0.55, 0.8, 3.05), (0.55, 0.8, 2.25), (0.55, 0.8, 1.45), (2.65, 3.0, 1.95),
                      (4.3, 4.5, 2.4), (6.35, 6.55, 2.4), (8.65, 8.95, 3.05), (8.65, 8.95, 1.55),
                      (6.69, 6.9, 3.05), (6.69, 6.9, 1.55), (10.09, 10.3, 2.3)):
        flecha(a, x0, y, x1, y)
    a.annotate("", (3.0, 2.9), (0.94, 2.9), arrowprops={"arrowstyle": "->", "lw": 0.7})
    for x, t in ((0.87, "etapa 1"), (3.6, "etapa 2"), (5.6, "etapa 3"), (7.8, "etapa 4"), (10.95, "etapa 5")):
        a.text(x, 0.45, t, ha="center", fontsize=7)
    a.text(4.7, 3.75, "un DSP48E2 en la Kria: producto y acumulador", ha="center", fontsize=7)
    a.plot([2.9, 2.9, 6.45, 6.45, 2.9], [0.95, 3.6, 3.6, 0.95, 0.95], color=G1, lw=0.6, ls="--")
    guardar(fig, "arquitectura")


@figura
def campos():
    fig, a = plt.subplots(figsize=(5.4, 1.6))
    a.set_xlim(-1, 50)
    a.set_ylim(0, 3.4)
    a.axis("off")
    filas = [(2.4, "k = w1·2¹⁸ + w2 (27 bits)", [(0, 18, "w2 extendido (18 bits)", "white"),
                                                 (18, 27, "w1 (+ préstamo)", G2)]),
             (1.2, "p = k·a (35 bits)", [(0, 18, "w2·a (18 bits con signo)", "white"),
                                         (18, 35, "w1·a − [w2·a < 0]", G2)]),
             (0.0, "sp = Σ de 7 productos (36 bits)", [(0, 18, "S2 = Σ w2·a", "white"),
                                                     (18, 36, "S1 − sp[17]", G2)])]
    for y, nombre, campos_ in filas:
        for b0, b1, t, g in campos_:
            x0, x1 = 48 - b1, 48 - b0
            a.add_patch(plt.Rectangle((x0, y), x1 - x0, 0.75, fc=g, ec="k", lw=0.6))
            a.text((x0 + x1) / 2, y + 0.37, t, ha="center", va="center", fontsize=7)
        a.text(48 - campos_[-1][1] - 0.5, y + 0.37, nombre, ha="right", va="center", fontsize=7)
    a.text(47.6, 3.25, "0", ha="right", fontsize=7)
    a.text(30.4, 3.25, "17", ha="left", fontsize=7)
    a.text(29.6, 3.25, "18", ha="right", fontsize=7)
    guardar(fig, "campos")


@figura
def ondas_mac():
    ondas.dibujar("58a-mac-doble-flujo", PNG / "58-ondas.png",
                  [("clk", "reloj"), ("val", "bit"), ("primero", "bit"), ("ultimo", "bit"),
                   ("a", "bus"), ("w1", "bus"), ("w2", "bus"), ("c", "bus"), ("cg3", "bit"),
                   ("t1", "bus"), ("t2", "bus"), ("val_sal", "bit"), ("y1", "bus"), ("y2", "bus")],
                  desde=0, hasta=23, formato="d")


@figura
def bd():
    """58b: el diseño de bloques de la DPU tal como lo exporta Vivado (evidencia/58b-bd.json), vista de datos e
    interrupción con el mapa de direcciones debajo. El diseño entero mide más de 5,5 in: los relojes y los
    resets van en el texto (tabla de puertos)."""
    from herramientas import bd_dibujo
    bd_dibujo.dibujar(bd_dibujo.cargar(Path(__file__).resolve().parents[1] / "evidencia" / "58b-bd.json"),
                      PNG / "58-bd.png", vista="datos", tabla=True)


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre]()
