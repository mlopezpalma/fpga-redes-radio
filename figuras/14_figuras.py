"""Figuras grandes del capítulo 14: celdas de Cyclone IV y V, el SoC de la DE10-Nano, la arquitectura de
14a-avalon-mm, su diagrama de tiempos (evidencia/trazas/14a-avalon-division.json), el caudal de Avalon,
los bloques M9K y M10K y el tiempo de una división por el puente.
Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/14-<nombre>.png.
Uso: python figuras/14_figuras.py [nombre ...]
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

from calculos import cap14 as C  # noqa: E402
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
    fig.savefig(PNG / f"14-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5, **kw):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7, **kw))
    if texto:
        a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.18):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.55", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, doble=False):
    a.annotate("", xy=(x1, y1), xytext=(x0, y0),
               arrowprops={"arrowstyle": "<->" if doble else "->", "lw": 0.7, "shrinkA": 0, "shrinkB": 0})


# ---------------------------------------------------------------- arquitectura de 14a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    a.set_xlim(0, 12)
    a.set_ylim(0, 6.2)
    a.axis("off")
    # entradas Avalon
    for y, t in [(5.3, "address,\nread, write"), (3.9, "writedata,\nbyteenable")]:
        a.text(-0.1, y, t, va="center", fontsize=7)
    caja(a, 1.6, 4.85, 1.9, 0.9, "¿2..5 y\nocupado?", fs=7)
    flecha(a, 1.2, 5.3, 1.6, 5.3)
    flecha(a, 3.5, 5.3, 11.0, 5.3)
    a.text(11.05, 5.3, "waitrequest", va="center", fontsize=7)
    caja(a, 1.6, 3.4, 1.9, 1.0, "máscara de\nbytes", fs=7)
    flecha(a, 1.2, 3.9, 1.6, 3.9)
    caja(a, 4.0, 3.9, 1.6, 0.6, "DIVIDENDO", gris="0.9", fs=7)
    caja(a, 4.0, 3.1, 1.6, 0.6, "DIVISOR", gris="0.9", fs=7)
    flecha(a, 3.5, 4.2, 4.0, 4.2)
    flecha(a, 3.5, 3.4, 4.0, 3.4)
    # motor de división
    caja(a, 6.2, 2.5, 3.0, 2.3, "", fs=7)
    a.text(7.7, 4.55, "una iteración por ciclo", ha="center", fontsize=7)
    caja(a, 6.3, 3.45, 1.4, 0.75, "2r + aᵢ − d\nW + 2 bits", fs=7)
    caja(a, 7.85, 3.45, 1.25, 0.75, "elige\nresta o no", fs=7)
    registro(a, 6.5, 2.7, 0.55, w=1.0)
    a.text(7.0, 2.97, "r", ha="center", va="center", fontsize=7, color="white")
    registro(a, 7.9, 2.7, 0.55, w=1.0)
    a.text(8.4, 2.97, "q", ha="center", va="center", fontsize=7, color="white")
    flecha(a, 5.6, 4.2, 6.2, 4.0)
    flecha(a, 5.6, 3.4, 6.4, 3.65)
    caja(a, 6.2, 1.5, 3.0, 0.7, "cuenta W → 0; ocupado", fs=7)
    # lectura
    caja(a, 9.7, 2.5, 1.0, 2.3, "mux\nde\nlectura", fs=7)
    flecha(a, 9.2, 3.6, 9.7, 3.6)
    registro(a, 10.9, 2.5, 2.3)
    flecha(a, 10.7, 3.6, 10.9, 3.6)
    flecha(a, 11.08, 3.6, 11.5, 3.6)
    a.text(11.5, 3.0, "read-\ndata", fontsize=7)
    a.text(6.0, 0.85, "gris oscuro = registro; lectura con latencia fija de 1 (registro de readdata)",
           ha="center", fontsize=7)
    a.text(6.0, 0.3, "escribir DIVISOR carga q ← dividendo, r ← 0 y ocupado ← 1 durante W ciclos",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- LE de Cyclone IV y ALM de Cyclone V
@figura
def celdas():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.6), gridspec_kw={"width_ratios": [1, 1.5]})
    for ax in (a, b):
        ax.axis("off")
    a.set_xlim(0, 5)
    a.set_ylim(0, 5)
    a.text(2.5, 4.7, "LE (Cyclone IV)", ha="center", fontsize=7.5)
    for k, y in enumerate((3.6, 3.2, 2.8, 2.4)):
        flecha(a, 0.2, y, 0.8, y)
    a.text(0.1, 4.0, "4 entradas", fontsize=7)
    caja(a, 0.8, 2.1, 1.4, 1.8, "LUT\nde 4", fs=7)
    caja(a, 0.8, 0.7, 1.4, 0.9, "acarreo", fs=7)
    flecha(a, 1.5, 0.2, 1.5, 0.7)
    flecha(a, 1.5, 1.6, 1.5, 2.1)
    flecha(a, 2.2, 3.0, 3.0, 3.0)
    registro(a, 3.0, 2.5, 1.0, w=0.5)
    a.text(3.25, 2.25, "FF", ha="center", fontsize=7)
    flecha(a, 3.5, 3.0, 4.5, 3.0)
    a.text(4.0, 3.15, "salida", fontsize=7)
    b.set_xlim(0, 7.5)
    b.set_ylim(0, 5)
    b.text(3.75, 4.7, "ALM (Cyclone V)", ha="center", fontsize=7.5)
    b.text(0.0, 4.1, "8 entradas", fontsize=7)
    for y in np.linspace(1.0, 3.8, 8):
        flecha(b, 0.1, y, 0.7, y)
    caja(b, 0.7, 2.5, 2.0, 1.5, "LUT\nadaptativa\n(ALUT)", fs=7)
    caja(b, 0.7, 0.8, 2.0, 1.5, "LUT\nadaptativa\n(ALUT)", fs=7)
    caja(b, 3.0, 2.6, 1.2, 1.3, "sumador\ncompleto", fs=7)
    caja(b, 3.0, 0.9, 1.2, 1.3, "sumador\ncompleto", fs=7)
    flecha(b, 3.6, 0.2, 3.6, 0.9)
    flecha(b, 3.6, 2.2, 3.6, 2.6)
    flecha(b, 3.6, 3.9, 3.6, 4.4)
    for y in (3.3, 1.6):
        flecha(b, 2.7, y, 3.0, y)
        flecha(b, 4.2, y, 4.8, y)
    for y in (3.4, 2.5, 1.6, 0.7):
        registro(b, 4.8, y - 0.3, 0.6, w=0.45)
        flecha(b, 5.25, y, 5.9, y)
    b.text(5.0, 4.2, "4 registros", fontsize=7)
    b.text(6.0, 2.1, "salidas", fontsize=7)
    b.text(3.75, 0.0, "una función de hasta 6 entradas o dos más pequeñas", ha="center", fontsize=7)
    guardar(fig, "celdas", comas=False)


# ---------------------------------------------------------------- la Cyclone V SoC de la DE10-Nano
@figura
def soc():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    a.set_xlim(0, 12)
    a.set_ylim(0, 6.4)
    a.axis("off")
    caja(a, 0.1, 0.5, 4.15, 5.5, "", gris="0.95")
    a.text(2.175, 5.65, "HPS (procesador duro)", ha="center", fontsize=7.5)
    caja(a, 0.4, 4.1, 1.75, 1.1, "Cortex-A9\nnúcleo 0", fs=7)
    caja(a, 2.35, 4.1, 1.75, 1.1, "Cortex-A9\nnúcleo 1", fs=7)
    caja(a, 0.4, 2.6, 3.7, 1.0, "interconector L3 y caché L2", fs=7)
    caja(a, 0.4, 0.8, 1.75, 1.3, "controlador\nde DDR3\n(1 GB)", fs=7)
    caja(a, 2.35, 0.8, 1.75, 1.3, "USB, Ethernet,\nSD, UART", fs=7)
    caja(a, 7.75, 0.5, 4.2, 5.5, "", gris="white")
    a.text(9.85, 5.65, "FPGA (Cyclone V)", ha="center", fontsize=7.5)
    caja(a, 7.95, 2.0, 1.55, 3.0, "interconector\nde Platform\nDesigner\n(AXI ↔\nAvalon)", fs=7)
    caja(a, 9.8, 4.0, 2.1, 0.9, "14a: divisor\nAvalon-MM", gris="0.85", fs=7)
    caja(a, 9.8, 2.6, 2.1, 0.9, "otros agentes", fs=7)
    caja(a, 9.8, 0.8, 2.1, 1.1, "anfitrión DMA\nde la FPGA", fs=7)
    puentes = [(4.95, "HPS → FPGA ligero, 32 bits"), (4.25, "HPS → FPGA, 32/64/128 bits"),
               (3.45, "FPGA → HPS, 32/64/128 bits"), (1.4, "FPGA → SDRAM")]
    for y, t in puentes:
        izq = "FPGA" in t.split("→")[0]
        if izq:
            flecha(a, 7.95 if y > 2 else 9.8, y, 4.25, y)
        else:
            flecha(a, 4.25, y, 7.95, y)
        a.text(6.1, y + 0.12, t, ha="center", fontsize=7)
    flecha(a, 9.5, 4.45, 9.8, 4.45)
    flecha(a, 9.5, 3.05, 9.8, 3.05)
    a.text(6.0, 0.1, "el programa de Linux ve 14a como memoria en la ventana del puente ligero",
           ha="center", fontsize=7)
    guardar(fig, "soc", comas=False)


# ---------------------------------------------------------------- diagrama de tiempos
SENALES = [("clk", "reloj"), ("avs_address", "bus"), ("avs_write", "bit"), ("avs_read", "bit"),
           ("avs_writedata", "bus"), ("avs_waitrequest", "bit"), ("ocupado", "bit"),
           ("avs_readdata", "bus")]


@figura
def ondas_division():
    """Dos ventanas de la misma traza, apiladas: el arranque y el final de la espera."""
    from PIL import Image
    partes = []
    for k, (d, h, t) in enumerate([(2, 16, "ciclos 2 a 16: escrituras y lectura del cociente en espera"),
                                   (32, 48, "ciclos 32 a 48: fin de la división, dato y lecturas")]):
        ruta = PNG / f"_14-ondas-{k}.png"
        ondas.dibujar("14a-avalon-division", ruta, SENALES, desde=d, hasta=h, ancho_in=5.4, titulo=t)
        partes.append(Image.open(ruta))
        ruta.unlink()
    alto = sum(p.height for p in partes)
    o = Image.new("RGB", (max(p.width for p in partes), alto), "white")
    y = 0
    for p in partes:
        o.paste(p, (0, y))
        y += p.height
    o.save(PNG / "14-ondas-division.png", dpi=(300, 300))


# ---------------------------------------------------------------- caudal de Avalon (eq:caudal)
@figura
def caudal():
    w = np.arange(0, 11)
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    for W, est, m in [(128, "-", "s"), (64, "--", "^"), (32, "-", "o"), (8, ":", "v")]:
        col = "k" if W in (128, 32) else G1
        a.plot(w, C.caudal(50, W, w), est, color=col, marker=m, ms=3, mfc="white", label=f"{W} bits")
    a.set_yscale("log")
    a.set_xlabel("ciclos de espera w por transferencia")
    a.set_ylabel("caudal a 50 MHz (MB/s)")
    a.set_yticks([5, 10, 20, 50, 100, 200, 400, 800])
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.legend(ncol=4, loc="upper right")
    a.set_ylim(3, 2000)
    guardar(fig, "caudal")


# ---------------------------------------------------------------- bloques M9K, M10K y 18 kbit
@figura
def memoria():
    W = np.arange(1, 49)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    for tipo, est, col in [("M10K", "-", "k"), ("M9K", "--", G1), ("18 kbit", ":", "k")]:
        a.step(W, [C.bloques(1024, x, tipo) for x in W], est, where="mid", color=col, label=tipo)
        cap = {"M10K": 10240, "M9K": 9216, "18 kbit": 18432}[tipo]
        b.step(W, [100 * 1024 * x / (C.bloques(1024, x, tipo) * cap) for x in W], est, where="mid",
               color=col, label=tipo)
    a.set_xlabel("anchura W (bits), 1024 palabras")
    a.set_ylabel("bloques")
    a.legend()
    for x in (10, 20, 40):
        a.axvline(x, color=G2, lw=0.5)
        b.axvline(x, color=G2, lw=0.5)
    b.set_xlabel("anchura W (bits)")
    b.set_ylabel("aprovechamiento (%)")
    b.set_ylim(0, 105)
    guardar(fig, "memoria")


# ---------------------------------------------------------------- una división por el puente (eq:puente)
@figura
def puente():
    f = np.linspace(25, 200, 100)
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    for tacc, est in [(0, ":"), (100, "-"), (200, "--"), (400, "-.")]:
        a.plot(f, 3 * tacc + 1000 * 32 / f, est, color="k" if tacc else G1,
               label=f"$t_{{acc}}$ = {tacc} ns" if tacc else "solo el cálculo, W/f")
    a.set_xlabel("frecuencia del divisor f (MHz)")
    a.set_ylabel("tiempo por división, W = 32 (ns)")
    a.set_ylim(0, 1800)
    a.legend(ncol=2)
    guardar(fig, "puente")


if __name__ == "__main__":
    for n in sys.argv[1:] or FIG:
        FIG[n]()
