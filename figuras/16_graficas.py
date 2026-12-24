"""Gráficas pequeñas del capítulo 16: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de los
experimentos de hdl/16a-correlador/placas/construir.py y del modelo de 16a, a través de calculos/cap16.py.
Salida: png/16-g-<nombre>.png.   Uso: python figuras/16_graficas.py [nombre ...]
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

from calculos import cap16 as C  # noqa: E402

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
        if a.get_xscale() == "linear" and not getattr(a, "sin_coma_x", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"16-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def arranque():
    pl = C.ev("16a-placas")
    f = np.logspace(0, 2, 60) * 1e6
    fig, (a, b) = panel()
    for n, est, et in (("tang_nano_20k", "k", "GW2AR-18"), ("tang_nano_9k", G1, "GW1NR-9")):
        bits = pl[n]["bits_configuracion"]
        a.loglog(f / 1e6, C.arranque_s(bits, f) * 1e3, "-", color=est, label=f"{et}, w = 1")
        a.loglog(f / 1e6, C.arranque_s(bits, f, 4) * 1e3, "--", color=est, label=f"{et}, w = 4")
    a.set_xlabel("reloj de configuración $f$ (MHz)")
    a.set_ylabel("$t_{conf}$ (ms)")
    a.legend(fontsize=7, loc="upper right")
    nombres, por_lut = [], []
    for n, et in (("tang_nano_9k", "GW1NR-9"), ("tang_nano_20k", "GW2AR-18")):
        p = pl[n]
        nombres.append(et)
        por_lut.append(p["bits_configuracion"] / p["uso"]["LUT4"]["available"])
    x = np.arange(2)
    b.bar(x, por_lut, 0.5, color="white", edgecolor="k", lw=0.6, label="resto (rutado, E/S…)")
    b.bar(x, [16, 16], 0.5, color="0.3", label="tabla de la LUT4")
    for xi, v in zip(x, por_lut):
        b.text(xi, v + 5, coma(round(v)), ha="center")
    b.set_xticks(x, nombres)
    b.sin_coma_x = True
    b.set_ylabel("bits de configuración por LUT4")
    b.set_ylim(0, 290)
    b.legend(fontsize=7, loc="lower center")
    guardar(fig, "arranque")


@grafica
def crc():
    d, filas = C.distancias()
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.5, 1]})
    m = np.zeros((16, 16))
    base = d["bits_trama"] - 64
    for f in filas:
        for p in f["crc"]:
            m[f["bit"], p[1] - base] = 1
    a.imshow(m, cmap="Greys", aspect="auto", interpolation="nearest", vmin=0, vmax=1.3)
    a.set_xticks(range(0, 16, 3))
    a.set_xlabel(f"bit del campo CRC (columna − {base})")
    a.set_ylabel("bit de INIT invertido")
    a.set_yticks(range(0, 16, 2))
    for y in range(1, 16, 2):
        a.axhline(y + 0.5, color=G2, lw=0.4)
    cab = d["lineas_cabecera"]
    for f in filas:
        for p in f["dato"]:
            b.plot(p[1], p[0] - cab, "ks", ms=3)
            b.text(p[1], p[0] - cab + (0.25 if f["bit"] % 2 == 0 else -0.35), str(f["bit"]), ha="center", fontsize=7)
    b.set_xlabel("columna en la trama")
    b.set_ylabel("trama")
    tr = sorted({p[0] - cab for f in filas for p in f["dato"]})
    b.set_yticks(tr)
    b.set_ylim(tr[0] - 0.8, tr[-1] + 0.8)
    guardar(fig, "crc")


@grafica
def distancia():
    d, filas = C.distancias()
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = np.array([f["bit"] for f in filas])
    uno = np.ones(len(x))
    crc = np.array([len(f["crc"]) for f in filas])
    cola = np.array([len(f["cola"]) for f in filas])
    a.bar(x, uno, 0.7, color="k", label="el bit de la tabla")
    a.bar(x, crc, 0.7, bottom=uno, color="0.6", label="CRC-16 de la trama")
    a.bar(x, cola, 0.7, bottom=uno + crc, color="white", edgecolor="k", lw=0.5, label="suma de la cola")
    a.axhline(1 + 8, color=G1, ls="--", lw=0.6, label="1 + 8 (CRC al azar)")
    a.set_xlabel("bit de INIT invertido")
    a.set_ylabel("bits distintos en el .fs")
    a.set_xticks(range(16))
    a.legend(fontsize=7, ncol=4, loc="upper center", bbox_to_anchor=(0.5, 1.18))
    a.set_ylim(0, 21)
    guardar(fig, "distancia")


@grafica
def rent():
    rt = C.ev("16a-rent")["disenos"]
    fig, (a, b) = panel()
    for ax, n in ((a, "16a-correlador"), (b, "43b-cordic")):
        v = rt[n]
        g = np.array([t["g"] for t in v["niveles"]])
        T = np.array([t["T"] for t in v["niveles"]])
        ax.loglog(g, T, "ko", ms=2.8, mfc="white")
        gg = np.logspace(0, math.log10(g.max()), 20)
        ax.loglog(gg, v["t"] * gg ** v["p"], "k-", lw=0.7)
        ax.set_title(f"{n}: p = {coma(round(v['p'], 2))}, t = {coma(round(v['t'], 1))}", fontsize=7)
        ax.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        ax.yaxis.set_major_formatter(plt.FuncFormatter(coma))
        ax.yaxis.set_minor_formatter(plt.NullFormatter())
        ax.set_xlabel("celdas del bloque, g")
        ax.set_ylabel("terminales, T")
    guardar(fig, "rent")


@grafica
def donath():
    g = np.logspace(0, 5, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for p, est in ((0.4, ":"), (0.6, "--"), (0.66, "-."), (0.75, "-")):
        L = g ** (p - 0.5) if p > 0.5 else np.ones_like(g)
        a.loglog(g, L, est, color="k", label=f"p = {coma(p)}")
    a.set_xlabel("celdas del diseño, g")
    a.set_ylabel(r"$\bar{L}$ relativa (en celdas)")
    a.legend(ncol=4, fontsize=7, loc="upper left")
    a.set_ylim(0.8, 40)
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "donath")


@grafica
def correlacion():
    c = C.COR.coeficientes()
    E = C.energia()
    ruido = C.COR.lfsr8(6 * C.COR.N)
    xs = c * 3 + ruido + c * 2
    y = C.COR.bloques(xs)
    fig, (a, b) = panel()
    k = np.arange(len(y))
    a.bar(k, np.array(y) / 1e3, 0.6, color=["k" if v > E / 2 else G2 for v in y])
    a.axhline(E / 2e3, color=G1, ls="--", lw=0.6)
    a.text(len(y) - 0.5, E / 2e3 + 25, "umbral E/2", ha="right", fontsize=7)
    a.set_xlabel("bloque (3 patrón, 6 ruido, 2 patrón)")
    a.set_ylabel("y (miles)")
    # Cauchy-Schwarz: y frente a la energía de x para bloques de ruido y el patrón escalado
    rng = np.random.default_rng(16)
    ex, yy = [], []
    for _ in range(300):
        x = rng.integers(-128, 128, C.COR.N)
        ex.append(math.sqrt(E * float(np.sum(x * x))))
        yy.append(abs(int(np.dot(c, x))))
    b.plot(np.array(ex) / 1e3, np.array(yy) / 1e3, "o", color=G1, ms=1.5)
    for s in (0.25, 0.5, 1.0):
        x = np.array(c) * s
        b.plot(math.sqrt(E * np.sum(x * x)) / 1e3, np.dot(c, x) / 1e3, "ks", ms=3)
    t = np.linspace(0, 560, 10)
    b.plot(t, t, "k-", lw=0.6)
    b.text(330, 400, "|y| = ‖c‖·‖x‖", fontsize=7, rotation=33)
    b.set_xlabel("‖c‖·‖x‖ (miles)")
    b.set_ylabel("|y| (miles)")
    guardar(fig, "correlacion")


@grafica
def ruido():
    yr, xs = C.ruido_lfsr()
    E = C.energia()
    sy = float(np.std(xs)) * math.sqrt(E)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.hist(yr / 1e3, bins=40, density=True, color="0.75", edgecolor="0.4", lw=0.3, label=f"ruido del LFSR ({len(yr)} bloques)")
    t = np.linspace(-6 * sy, 6 * sy, 300)
    a.plot(t / 1e3, 1e3 * np.exp(-t ** 2 / (2 * sy ** 2)) / (sy * math.sqrt(2 * math.pi)), "k-",
           label=r"normal, $\sigma_y = \sigma_x\,\sqrt{E}$")
    a.axvline(E / 2e3, color="k", ls="--", lw=0.6)
    a.axvline(E / 1e3, color="k", lw=1.2)
    a.text(E / 2e3 + 8, a.get_ylim()[1] * 0.8, "umbral E/2", fontsize=7)
    a.text(E / 1e3 - 8, a.get_ylim()[1] * 0.8, "patrón: E", fontsize=7, ha="right")
    a.set_xlabel("y (miles)")
    a.set_ylabel("densidad")
    a.legend(fontsize=7, loc="upper left")
    guardar(fig, "ruido")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
