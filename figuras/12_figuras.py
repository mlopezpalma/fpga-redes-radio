"""Figuras grandes del capítulo 12: precio frente a celdas de las placas (placas.json), LUT de 4 frente a LUT de 6 de
los diseños del libro (evidencia del banco), ocupación de cada diseño en cada placa, Fmax de 12a-carga frente a la
ocupación (evidencia/12a-ocupacion.json), la arquitectura de 12a y su diagrama de tiempos
(evidencia/trazas/12a-carga-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/12-<nombre>.png.
Uso: python figuras/12_figuras.py [nombre ...]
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

from calculos import cap12 as C  # noqa: E402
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


def guardar(fig, nombre):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"12-{nombre}.png", dpi=300, bbox_inches="tight", pad_inches=0.03)
    plt.close(fig)


# desplazamiento de cada etiqueta (puntos) para que no se pisen
DESPL = {"ebaz4205": (-4, 6, "right"), "tang_primer_25k": (-4, 5, "right"), "colorlight_i5": (4, 6, "left"),
         "colorlight_5a75b": (-2, -13, "right"), "tang_nano_20k": (4, -5, "left"), "gatemate": (4, -6, "left"),
         "kv260": (-4, 5, "right"), "kr260": (4, 5, "left"), "de10_nano": (4, 6, "left"),
         "arty_a7": (4, -2, "left"), "polarfire_disco": (-4, 8, "right"), "pynq_z2": (-4, -6, "right"),
         "ulx3s": (4, -6, "left"), "orangecrab": (4, 4, "left"), "pluto": (4, -5, "left"), "basys3": (4, 3, "left"),
         "tang_mega_138k": (-4, 5, "right"), "de10_lite": (-4, 4, "right")}


@figura
def precio_celdas():
    f = C.comparables()
    fr = sorted(C.pareto(f), key=lambda x: x["precio"])
    fig, a = plt.subplots(figsize=(5.4, 3.6))
    p = np.logspace(0.9, 3.5, 50)
    for c in (0.5, 2, 8):   # rectas de coste constante, {eq:coste}
        a.loglog(p, p / c * 1000, color=G2, lw=0.5, ls=":")
        xl = min(2400, 3.5e5 * c / 1000)
        a.text(xl, xl / c * 1000, f"{coma(c)} USD por mil", fontsize=7, color=G1, ha="right", va="bottom",
               rotation=33)
    a.step([x["precio"] for x in fr], [x["celdas"] for x in fr], "k", where="post", lw=0.6)
    for x in f:
        a.plot(x["precio"], x["celdas"], "o" if "AMD" in x["fabricante"] else "s" if "Lattice" in x["fabricante"]
               else "^" if "Gowin" in x["fabricante"] else "D", ms=4,
               mfc=G2 if x["falta_precio"] else "k", mec="k", mew=0.5)
        dx, dy, ha = DESPL.get(x["alias"], (4, 2, "left"))
        a.annotate(x["nombre"], (x["precio"], x["celdas"]), xytext=(dx, dy), textcoords="offset points",
                   fontsize=7, ha=ha, va="center")
    a.set_xlim(8, 3000)
    a.set_ylim(800, 4e5)
    a.set_xlabel("precio (USD, placas.json)")
    a.set_ylabel("celdas lógicas o LUT (según fabricante)")
    for m, n in (("o", "AMD"), ("s", "Lattice"), ("^", "Gowin"), ("D", "otros")):
        a.plot([], [], m, mfc="white", mec="k", ms=4, label=n)
    a.plot([], [], "o", mfc=G2, mec="k", ms=4, label="precio a verificar")
    a.legend(loc="upper left", fontsize=7)
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{v:g}"))
    guardar(fig, "precio-celdas")


@figura
def relacion_lut():
    pares = C.relacion_lut()
    fig, a = plt.subplots(figsize=(5.0, 3.2))
    x = np.array([k for *_, k in pares], float)
    y = np.array([i for _, i, _ in pares], float)
    t = np.logspace(1, 3.6, 10)
    for r, ls in ((1, "-"), (2, "--"), (4, ":")):
        a.loglog(t, r * t, color=G1, lw=0.6, ls=ls)
        a.text(t[-1], r * t[-1], f"ρ = {r}", fontsize=7, ha="left", va="center")
    a.loglog(x, y, "o", mfc="white", mec="k", ms=4)
    for (n, i, k) in pares:
        if n in ("43b-cordic", "06a-barrido", "07a-suma-ventana", "43a-nco", "12a-carga", "03a-segmentado"):
            a.annotate(n, (k, i), xytext=(4, -3), textcoords="offset points", fontsize=7)
    a.set_xlabel("LUT de 6 entradas en el K26 (Vivado, rutado)")
    a.set_ylabel("LUT de 4 en la iCE40 (yosys)")
    a.set_xlim(15, 6000)
    guardar(fig, "relacion-lut")


@figura
def ocupacion():
    m = np.array(C.matriz())
    nombres = [dict((t[0], t[1]) for t in C.TABLA)[al] for al, _ in C.CAPACIDAD]
    fig, a = plt.subplots(figsize=(5.4, 3.2))
    a.imshow(np.clip(m, 0, 1.2), cmap="Greys", vmin=0, vmax=1.6, aspect="auto")
    for i in range(m.shape[0]):
        for j in range(m.shape[1]):
            v = m[i, j]
            txt = "sin DSP" if np.isinf(v) else "no cabe" if v > 1 else f"{100 * v:.1f}".replace(".", ",")
            a.text(j, i, txt, ha="center", va="center", fontsize=7, color="white" if v > 0.9 else "k")
    a.set_xticks(range(len(nombres)))
    a.set_xticklabels(nombres, fontsize=7)
    a.set_yticks(range(len(C.DISENOS)))
    a.set_yticklabels(C.DISENOS, fontsize=7)
    a.tick_params(length=0)
    for s in a.spines.values():
        s.set_visible(False)
    a.set_title("ocupación u (%) de cada diseño en cada placa", fontsize=7.5)
    guardar(fig, "ocupacion")


@figura
def fmax_ocupacion():
    b, bt = C.barrido(), C.barrido(tiempos=True)
    fig, (a, t) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    for fam, m, nom in (("ecp5", "s", "ECP5"), ("ice40", "o", "iCE40"), ("ice40_global", "^", "iCE40, a K/2")):
        if not b.get(fam):
            continue
        for _, u, fs in b[fam]:
            a.plot([100 * u] * len(fs), fs, m, mfc="white", mec=G1, ms=2.5, mew=0.5)
        a.plot([100 * u for _, u, _ in b[fam]], [np.median(fs) for *_, fs in b[fam]], "k-", marker=m, ms=3,
               mfc="white", lw=0.7, label=nom)
    a.set_xlim(0, 100)
    a.set_ylim(0, None)
    a.set_xlabel("ocupación u (%)")
    a.set_ylabel("Fmax de nextpnr (MHz)")
    a.legend(loc="lower left", fontsize=7)
    for fam, m, nom in (("ice40", "o", "iCE40"), ("ice40_global", "^", "iCE40, a K/2"), ("ecp5", "s", "ECP5")):
        if not bt.get(fam):
            continue
        t.semilogy([100 * u for _, u, _ in bt[fam]], [np.median(s) for *_, s in bt[fam]], "k-", marker=m, ms=3,
                   mfc="white", lw=0.7, label=nom)
    t.set_xlim(0, 100)
    t.set_xlabel("ocupación u (%)")
    t.set_ylabel("colocación y rutado (s)")
    t.legend(loc="lower right", fontsize=7)
    for x in (a, t):
        x.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    t.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(w_pad=1.5)
    guardar(fig, "fmax-ocupacion")


def caja(a, x, y, w, h, txt, fc="white"):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08", fc=fc, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, txt, ha="center", va="center", fontsize=7)


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops=dict(arrowstyle="-|>", lw=0.6, color="k", mutation_scale=7))


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    for j, (i, nom) in enumerate(((0, "unidad 0"), (1, "unidad 1"), (2, "unidad K − 1"))):
        x = 0.2 + 1.85 * j
        a.add_patch(plt.Rectangle((x - 0.1, 0.35), 1.65, 2.5, fc="0.95", ec=G1, lw=0.5, ls="--"))
        a.text(x + 0.72, 2.95, nom, ha="center", fontsize=7)
        caja(a, x, 2.05, 1.45, 0.5, "LFSR l (16 FF)\n+ 3 XOR")
        caja(a, x, 1.2, 1.45, 0.5, "a ← a + (l ⊕ l₊₁)\n16 FF + acarreo")
        caja(a, x, 0.45, 1.45, 0.45, "x ← x₋₁ ⊕ a\n16 FF")
        flecha(a, x + 0.5, 2.05, x + 0.5, 1.7)
        flecha(a, x + 0.72, 1.2, x + 0.72, 0.9)
        if j < 2:
            flecha(a, x + 1.45, 0.67, x + 1.85, 0.67)
            flecha(a, x + 1.85 + 0.2, 2.2, x + 1.45, 1.55)
    a.text(1.75 + 1.85, 0.05, "· · ·", ha="center", fontsize=9)
    flecha(a, 0.2 + 3.7 + 1.45, 0.67, 5.75, 0.67)
    a.text(5.8, 0.67, "firma", va="center", fontsize=7)
    caja(a, 0.2, 3.25, 3.2, 0.45, "cuenta (32 FF): en = (cuenta ≠ CICLOS)")
    a.text(3.55, 3.47, "en habilita todos los registros\nfin = 1 al parar", va="center", fontsize=7)
    a.set_xlim(0, 6.4)
    a.set_ylim(-0.05, 3.8)
    a.axis("off")
    guardar(fig, "arquitectura")


@figura
def ondas_arranque():
    """Diagrama de tiempos desde la traza real. Los buses cambian en cada ciclo, así que se dibujan aquí, con el
    valor hexadecimal dentro de cada tramo de un ciclo (ondas.py solo rotula tramos de dos ciclos o más)."""
    import json
    d = json.loads((ondas.TRAZAS / "12a-carga-arranque.json").read_text(encoding="utf-8"))
    desde, hasta = 0, 11
    senales = [("rst", "bit"), ("u[0].l", "bus"), ("u[0].a", "bus"), ("u[0].x", "bus"), ("firma", "bus")]
    fig, a = plt.subplots(figsize=(5.4, 0.25 + 0.36 * (len(senales) + 1)))
    y = 0.0
    for nombre, tipo in reversed(senales):
        v = d["datos"][nombre][desde:hasta]
        if tipo == "bit":
            xs, ys = [], []
            for k, b in enumerate(v):
                xs += [desde + k, desde + k + 1]
                ys += [y + 0.8 * (b or 0)] * 2
            a.plot(xs, ys, "k", lw=0.8)
        else:
            k0 = 0
            for k in range(1, len(v) + 1):
                if k == len(v) or v[k] != v[k0]:
                    x0, x1 = desde + k0, desde + k
                    a.fill([x0 + .08, x0 + .2, x1 - .08, x1 + .08, x1 - .08, x0 + .2],
                           [y + .4, y + .8, y + .8, y + .4, y, y], facecolor="0.92", edgecolor="k", lw=0.6)
                    a.text((x0 + x1) / 2, y + .4, f"{v[k0]:x}", ha="center", va="center", fontsize=7)
                    k0 = k
        a.text(desde - 0.3, y + 0.4, nombre, ha="right", va="center", fontsize=7.5)
        y += 1.0
    xs, ys = [], []
    for k in range(desde, hasta):
        xs += [k, k, k + 0.5, k + 0.5]
        ys += [0, 0.8, 0.8, 0]
    a.plot(xs, [y + v for v in ys], "k", lw=0.6)
    a.text(desde - 0.3, y + 0.4, "clk", ha="right", va="center", fontsize=7.5)
    a.set_xlim(desde - 1.6, hasta + 0.2)
    a.set_ylim(-0.2, y + 1)
    a.set_yticks([])
    a.set_xticks(range(desde, hasta + 1))
    a.set_xlabel("ciclo de reloj (valores en hexadecimal)")
    for sp in ("left", "top", "right"):
        a.spines[sp].set_visible(False)
    guardar(fig, "ondas-arranque")


if __name__ == "__main__":
    for n in (sys.argv[1:] or FIG):
        FIG[n]()
        print("ok", n)
