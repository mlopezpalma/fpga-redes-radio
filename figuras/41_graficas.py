"""Gráficas pequeñas del capítulo 41: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap41.py, que usa el modelo de hdl/41a-estereo-sad.
Salida: png/41-g-<nombre>.png.   Uso: python figuras/41_graficas.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap41 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def guardar(fig, nombre):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        if a.get_xscale() == "linear" and not getattr(a, "categorico", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"41-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def profundidad():
    fig, (a, b) = panel(2)
    d = np.arange(1, 64)
    a.plot(d, C.profundidad(d), "k")
    for dd in (1, 4, 15):
        a.plot(dd, C.profundidad(dd), "ko", ms=3)
        a.annotate(f"d = {dd}: {coma(round(float(C.profundidad(dd)), 2))} m", (dd, C.profundidad(dd)),
                   xytext=(6, 2), textcoords="offset points")
    a.set_xlabel("disparidad d (píxeles)")
    a.set_ylabel("Z (m)")
    a.set_yscale("log")
    a.set_ylim(0.3, 40)
    # derecha: la hipérbola en ejes inversos es una recta
    a2 = b
    a2.plot(1 / d, C.profundidad(d), "k")
    a2.set_xlabel("1/d (1/píxel)")
    a2.set_ylabel("Z (m)")
    a2.set_title("Z es proporcional a 1/d", fontsize=7)
    guardar(fig, "profundidad")


@grafica
def error_z():
    fig, (a, b) = panel(2)
    z = np.linspace(0.3, 6, 200)
    a.plot(z, 100 * C.error_z(z), "k", label="δd = 1 píxel")
    a.plot(z, 100 * C.error_z(z, 0.25), color=G1, ls="--", label="δd = ¼ de píxel")
    a.set_xlabel("Z (m)")
    a.set_ylabel("δZ (cm)")
    a.legend()
    # derecha: error relativo, lineal en Z
    b.plot(z, 100 * C.error_z(z) / z, "k")
    b.plot(z, 100 * C.error_z(z, 1, C.focal_px(160)) / z, color=G1, ls=":")
    b.text(4.0, 100 * C.error_z(4.0, 1, C.focal_px(160)) / 4.0 - 25, "160 píxeles", color=G1)
    b.text(3.6, 100 * C.error_z(3.6) / 3.6 + 6, "640 píxeles")
    b.set_xlabel("Z (m)")
    b.set_ylabel("δZ / Z (%)")
    guardar(fig, "error-z")


@grafica
def sad():
    fig, (a, b) = panel(2)
    c1, g1 = C.curva_sad(90, 120)
    a.plot(range(16), c1, "ko-", ms=2.5)
    a.axvline(g1, color=G2, lw=0.6, ls="--")
    a.text(g1 + 0.3, c1.max() * 0.9, "d verdadera", color=G1)
    a.set_xlabel("d (píxeles)")
    a.set_ylabel("SAD")
    a.set_title("dentro de la caja (d = 12)", fontsize=7)
    c2, g2 = C.curva_sad(60, 104)
    b.plot(range(16), c2, "ko-", ms=2.5)
    b.axvline(g2, color=G2, lw=0.6, ls="--")
    b.set_xlabel("d (píxeles)")
    b.set_title(f"en el disco (d = {g2})", fontsize=7)
    guardar(fig, "sad")


@grafica
def ruido():
    fig, (a, b) = panel(2)
    s = np.array([1, 2, 4, 8, 12, 16])
    med = [C.sad_correcta(x) for x in s]
    ss = np.linspace(0, 17, 50)
    a.plot(ss, 9 * 2 * ss / math.sqrt(math.pi), color=G1, label="9 · 2σ/√π")
    a.plot(s, med, "ko", ms=3, label="escena")
    a.set_xlabel("σ del ruido (niveles)")
    a.set_ylabel("SAD media en d verdadera")
    a.legend()
    # derecha: histograma de |nL − nR| con σ = 8 frente a la seminormal
    rng = np.random.default_rng(36)
    x = np.abs(np.rint(rng.normal(0, 8, 200000)) - np.rint(rng.normal(0, 8, 200000)))
    b.hist(x, bins=np.arange(0, 50, 2), density=True, color=G2)
    u = np.linspace(0, 48, 100)
    b.plot(u, 2 / (math.sqrt(2 * math.pi) * 8 * math.sqrt(2)) * np.exp(-u ** 2 / (4 * 64)), "k")
    b.axvline(16 / math.sqrt(math.pi), color="k", ls="--", lw=0.6)
    b.set_xlabel("|nL − nR| con σ = 8")
    b.set_ylabel("densidad")
    guardar(fig, "ruido")


@grafica
def operaciones():
    fig, (a, b) = panel(2)
    w = np.arange(3, 16, 2)
    a.plot(w, [C.operaciones(x)[0] for x in w], "ko-", ms=2.5, label="directa")
    a.plot(w, [C.operaciones(x)[1] for x in w], "o-", color=G1, ms=2.5, label="por columnas")
    a.set_xlabel("ventana W")
    a.set_ylabel("operaciones/píxel, D = 16")
    a.set_xticks(w)
    a.legend()
    b.plot(w, [C.operaciones(x)[0] / C.operaciones(x)[1] for x in w], "ko-", ms=2.5)
    b.plot(w, (2 * w ** 2 - 1) / (3 * w - 2), color=G2, lw=0.6)
    b.set_xticks(w)
    b.set_xlabel("ventana W")
    b.set_ylabel("ahorro")
    guardar(fig, "operaciones")


@grafica
def caudal():
    fig, (a, b) = panel(2)
    nombres = ["QQVGA", "VGA", "720p", "1080p", "4K"]
    px = np.array([160 * 120, 640 * 480, 1280 * 720, 1920 * 1080, 3840 * 2160])
    for f, est, lab in ((200e6, "k", "200 MHz"), (100e6, G1, "100 MHz")):
        a.plot(range(5), f / px, "o-", color=est, ms=2.5, label=lab)
    a.axhline(30, color=G2, ls="--", lw=0.6)
    a.text(0.1, 34, "30 imágenes/s", color=G1)
    a.set_yscale("log")
    a.set_xticks(range(5), nombres)
    a.categorico = True
    a.set_ylabel("imágenes/s")
    a.legend()
    # derecha: latencia de la ventana (una línea) frente a la imagen entera
    anchos = np.array([160, 640, 1280, 1920, 3840])
    b.plot(range(5), (anchos + 1 + 10) / 200e6 * 1e6, "ko-", ms=2.5, label="en flujo")
    b.plot(range(5), px / 200e6 * 1e6, "o--", color=G1, ms=2.5, label="imagen a imagen")
    b.set_yscale("log")
    b.set_xticks(range(5), nombres)
    b.categorico = True
    b.set_ylabel("latencia a 200 MHz (µs)")
    b.legend()
    guardar(fig, "caudal")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
        print("png/41-g-" + n + ".png")
