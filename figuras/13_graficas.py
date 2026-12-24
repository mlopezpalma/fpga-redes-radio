"""Gráficas pequeñas del capítulo 13: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap13.py (modelos de 13a y 13b, caudales medidos por los bancos y trazas de la simulación).
Salida: png/13-g-<nombre>.png.   Uso: python figuras/13_graficas.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap13 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
TRAZAS = C.EVID / "trazas"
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
        if a.get_xscale() == "linear" and not getattr(a, "etiquetas_x", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear" and not getattr(a, "etiquetas_y", False):
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"13-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def apreton():
    """Traza de 13b (skid): VALID, READY y los apretones de la salida; a la derecha, la cuenta acumulada."""
    d = json.loads((TRAZAS / "13b-axis-modo2.json").read_text())["datos"]
    v, r = np.array(d["m_axis_tvalid"]), np.array(d["m_axis_tready"])
    k = np.arange(len(v))
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.5, 1]})
    a.step(k, v + 2.4, where="post", color="k")
    a.step(k, r + 1.2, where="post", color="k")
    t = v * r
    for i in np.flatnonzero(t):
        a.add_patch(plt.Rectangle((i, 0), 1, 0.8, fc="0.75", ec="k", lw=0.5))
    a.set_yticks([0.4, 1.7, 2.9], ["V·R", "TREADY", "TVALID"])
    a.etiquetas_y = True
    a.set_xlabel("ciclo")
    a.set_ylim(-0.2, 3.6)
    b.step(k + 1, np.cumsum(t), where="post", color="k", label="datos que pasan")
    b.plot(k + 1, k + 1, ls="--", color=G1, label="un dato por ciclo")
    b.set_xlabel("ciclos K")
    b.set_ylabel("Σ V·R")
    b.legend(loc="upper left")
    guardar(fig, "apreton")


@grafica
def lite():
    lc = json.loads((C.EVID / "13a-caudal.json").read_text())
    qs = [0.25, 0.5, 0.75, 1.0]
    fig, (a, b) = panel()
    a.plot(qs, [lc[f"q{q}"]["escritura"] for q in qs], "ks-", ms=3, label="escritura")
    a.plot(qs, [lc[f"q{q}"]["lectura"] for q in qs], "o-", color=G1, ms=3, label="lectura")
    a.set_xlabel("probabilidad q de BREADY / RREADY")
    a.set_ylabel("ciclos por transacción $N_c$")
    a.legend()
    nombres = ["AXI-Lite\nescritura", "AXI-Lite\nlectura", "AXI-Stream\n16 bits"]
    vals = [C.caudal_lite(lc["ciclos_escritura"]) / 1e6, C.caudal_lite(lc["ciclos_lectura"]) / 1e6,
            2 * C.F_PL / 1e6]
    b.bar(range(3), vals, color=["0.3", "0.6", "0.85"], ec="k", lw=0.5)
    b.set_xticks(range(3), nombres)
    b.etiquetas_x = True
    b.set_ylabel("MB/s a 100 MHz")
    guardar(fig, "lite")


@grafica
def little():
    lat = np.arange(1, 65)
    fig, (a, b) = panel()
    for n, ls in ((1, "-"), (4, "--"), (16, ":")):
        a.plot(lat, [C.little(n, l) for l in lat], color="k", ls=ls, label=f"N = {n}")
    a.set_xlabel("latencia L (ciclos)")
    a.set_ylabel("transacciones por ciclo X")
    a.legend()
    ns = np.arange(1, 33)
    for l, c in ((8, "k"), (30, G1)):
        b.plot(ns, [C.little(n, l) for n in ns], color=c, label=f"L = {l}")
        b.axvline(l, color=c, lw=0.5, ls=":")
    b.set_xlabel("transacciones pendientes N")
    b.set_ylabel("X")
    b.legend(loc="lower right")
    guardar(fig, "little")


@grafica
def wstrb():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    filas = [("r (antes)", C.EJ_R), ("w (bus)", C.EJ_W), ("r' (después)", C.wstrb(C.EJ_R, C.EJ_W, C.EJ_STRB))]
    for j, (nombre, v) in enumerate(filas):
        y = 2 - j
        for i in range(4):
            byte = v >> (8 * (3 - i)) & 0xFF
            hab = C.EJ_STRB >> (3 - i) & 1
            gris = "0.75" if (hab and j > 0) else "white"
            a.add_patch(plt.Rectangle((i, y * 0.9), 0.95, 0.7, fc=gris, ec="k", lw=0.6))
            a.text(i + 0.47, y * 0.9 + 0.35, f"{byte:02X}", ha="center", va="center")
        a.text(-0.1, y * 0.9 + 0.35, nombre, ha="right", va="center")
    for i in range(4):
        b = C.EJ_STRB >> (3 - i) & 1
        a.text(i + 0.47, 2.65, f"strb[{3 - i}] = {b}", ha="center", fontsize=7)
    a.set_xlim(-1.3, 4.1)
    a.set_ylim(-0.1, 2.9)
    a.axis("off")
    guardar(fig, "wstrb")


@grafica
def espera_p1():
    cq = C.caudal_13b()
    q = np.linspace(0.02, 1, 100)
    qm = [x / 10 for x in range(1, 11)]
    fig, (a, b) = panel()
    a.plot(q, q, color=G1, label="segmentado y skid: q")
    a.plot(q, C.espera_p1(q), "k", label="espera: q/(1+q)")
    a.plot(qm, [cq["2"][f"1.0_{x}"] for x in qm], "^", color=G1, ms=3, mfc="none")
    a.plot(qm, [cq["0"][f"1.0_{x}"] for x in qm], "ks", ms=3, mfc="none")
    a.set_xlabel("probabilidad q de TREADY")
    a.set_ylabel("datos por ciclo η")
    a.legend(loc="upper left")
    err = [cq["0"][f"1.0_{x}"] - C.espera_p1(x) for x in qm]
    b.axhline(0, color=G1, lw=0.5)
    b.plot(qm, err, "ks", ms=3, mfc="none")
    b.set_ylim(-0.03, 0.03)
    b.set_xlabel("q")
    b.set_ylabel("medido − teoría")
    guardar(fig, "espera-p1")


@grafica
def espera():
    cq = C.caudal_13b()
    p = np.linspace(0.02, 1, 100)
    pm = [x / 10 for x in range(1, 11)]
    fig, (a, b) = panel()
    a.plot(p, p, color=G1, label="cota: p")
    a.plot(p, [C.AXIS.caudal_espera(x, 1.0) for x in p], "k", label="espera, q = 1")
    a.plot(pm, [cq["0"][f"{x}_1.0"] for x in pm], "ks", ms=3, mfc="none")
    a.set_xlabel("probabilidad p de la fuente")
    a.set_ylabel("η")
    a.legend(loc="upper left")
    for q, ls in ((1.0, "-"), (0.5, "--"), (0.25, ":")):
        b.plot(p, [C.AXIS.caudal_espera(x, q) for x in p], color="k", ls=ls, label=f"q = {coma(q)}")
    b.plot([0.5, 0.7], [cq["0"]["0.5_0.5"], cq["0"]["0.7_0.7"]], "ks", ms=3, mfc="none")
    b.plot([0.7], [C.AXIS.caudal_espera(0.7, 0.7)], "+", color=G1, ms=5)
    b.set_xlabel("p")
    b.set_ylabel("η espera")
    b.legend(loc="upper left")
    guardar(fig, "espera")


@grafica
def rafaga():
    n = np.arange(1, 257)
    fig, (a, b) = panel()
    for c, ls in ((1, "-"), (4, "--"), (16, ":")):
        a.semilogx(n, C.rafaga(n, c), color="k", ls=ls, label=f"c = {c}")
    a.set_xlabel("longitud de la ráfaga n")
    a.set_ylabel("eficiencia η")
    a.legend(loc="lower right")
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    # caudal en MB/s con 128 bits a 100 MHz y c = 4
    b.semilogx(n, 16 * 100 * C.rafaga(n, 4), "k")
    b.axhline(1600, color=G1, ls="--", lw=0.6)
    b.text(1.2, 1500, "16 B · 100 MHz", va="top", fontsize=7, color=G1)
    b.set_xlabel("n")
    b.set_ylabel("MB/s (128 bits, c = 4)")
    b.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    guardar(fig, "rafaga")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
        print("png/13-g-" + nombre + ".png")
