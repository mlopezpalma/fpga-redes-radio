"""Figuras grandes del capítulo 55: la red, sus mapas, los line buffers en BRAM, el plegado, la arquitectura
de 55a, el diagrama de tiempos de la traza y la precisión medida.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Los números salen de calculos/cap55.py, del modelo
de hdl/55a-conv2d y de evidencia/trazas/55a-plegado.json.
Salida: png/49-<nombre>.png.   Uso: python figuras/55_figuras.py [nombre ...]
"""
import importlib.util
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyArrowPatch, Rectangle  # noqa: E402

import ondas  # noqa: E402
from calculos import cap55 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.9})
PNG = Path(__file__).resolve().parent / "png"
FIGURAS = {}
G1, G2 = "0.45", "0.7"
M = C.M


def figura(f):
    FIGURAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre):
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"55-{nombre}.png", dpi=300)
    plt.close(fig)


def miles(n):
    return f"{n:,}".replace(",", " ")


def flecha(a, x0, y0, x1, y1):
    a.add_patch(FancyArrowPatch((x0, y0), (x1, y1), arrowstyle="-|>", mutation_scale=7, lw=0.7, color="k"))


# ---------------------------------------------------------------- la red
@figura
def red():
    fig, a = plt.subplots(figsize=(5.4, 1.9))
    capas = [("28 × 28 × 1", 28, 1), ("26 × 26 × 4", 26, 4), ("13 × 13 × 4", 13, 4),
             ("11 × 11 × 8", 11, 8), ("5 × 5 × 8", 5, 8), ("10", 1, 10)]
    ops = ["conv 3 × 3\n1 → 4, ReLU", "máx. 2 × 2", "conv 3 × 3\n4 → 8, ReLU", "máx. 2 × 2", "densa\n200 → 10"]
    mac = [miles(f["mac"]) + " MAC" for f in M.operaciones()]
    mac = [mac[0], "", mac[1], "", mac[2]]
    x = 0.0
    xs = []
    for i, (txt, h, c) in enumerate(capas):
        alto = 0.25 + 1.2 * h / 28
        ancho = 0.12 + 0.05 * min(c, 10)
        for k in range(min(c, 4)):
            a.add_patch(Rectangle((x + 0.06 * k, 1 - alto / 2 - 0.06 * k), ancho, alto, fc="0.85" if i else "0.6",
                                  ec="k", lw=0.5))
        a.text(x + ancho / 2, 1 - alto / 2 - 0.35, txt, ha="center", va="top", fontsize=7)
        xs.append((x, x + ancho + 0.2))
        x += ancho + 1.5
    for i, op in enumerate(ops):
        x0, x1 = xs[i][1], xs[i + 1][0]
        flecha(a, x0, 1.0, x1 - 0.05, 1.0)
        a.text((x0 + x1) / 2, 1.08, op, ha="center", va="bottom", fontsize=7)
        if mac[i]:
            a.text((x0 + x1) / 2, 0.9, mac[i], ha="center", va="top", fontsize=7, color=G1)
    a.text(xs[1][0], 1.95, "55a-conv2d (HDL, en flujo)", fontsize=7)
    a.plot([xs[0][1], xs[4][0] + 0.3], [1.9, 1.9], color="k", lw=0.6)
    a.text(xs[4][1] + 0.1, 1.95, "modelo (o 53a)", fontsize=7)
    a.set_xlim(-0.1, x - 0.6)
    a.set_ylim(-0.1, 2.15)
    a.axis("off")
    fig.tight_layout(pad=0.2)
    guardar(fig, "red")


@figura
def mapas():
    R = M.carga_red()
    d = np.load(M.AQUI / "tb" / "mnist16.npz")
    fig, ax = plt.subplots(3, 8, figsize=(5.4, 2.9))
    for col, i in enumerate((0, 1)):
        img = d["x"][i].astype(np.int64)
        out = M.capas(R, img)
        base = 4 * col
        ax[0, base].imshow(img, cmap="gray_r", vmin=0, vmax=255)
        ax[0, base].set_title(f"entrada ({d['y'][i]})", fontsize=7)
        for o in range(4):
            ax[1, base + o].imshow(out["c1"][:, :, o], cmap="gray_r", vmin=0, vmax=255)
            ax[1, base + o].set_title(f"c1 · {o}", fontsize=7)
        for o in range(4):
            ax[2, base + o].imshow(out["c2"][:, :, 2 * o], cmap="gray_r", vmin=0, vmax=255)
            ax[2, base + o].set_title(f"c2 · {2 * o}", fontsize=7)
        for k in range(1, 4):
            ax[0, base + k].axis("off")
        ax[0, base + 2].text(0, 14, f"clase: {int(out['logits'].argmax())}", fontsize=7)
    for a in ax.flat:
        a.set_xticks([])
        a.set_yticks([])
    fig.tight_layout(pad=0.2, h_pad=0.4, w_pad=0.2)
    guardar(fig, "mapas")


@figura
def lineas():
    W = np.arange(8, 2049, 8)
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    for ci, ls in ((1, "-"), (4, "--"), (16, "-."), (64, ":")):
        a.step(W, [C.bloques(w, 16 * ci) for w in W], where="mid", ls=ls, color="k", label=f"$C_I$ = {ci}")
    for w, n in ((640, "VGA"), (1280, "720p"), (1920, "1080p")):
        a.axvline(w, color=G2, lw=0.5)
        a.text(w + 15, 180, n, fontsize=7, color=G1, va="center")
    a.set_yscale("log")
    a.set_ylim(top=400)
    a.set_xlabel("W, píxeles por línea (K = 3, 8 bits por canal)")
    a.set_ylabel("bloques de 18 kbit")
    a.legend(loc="lower center", bbox_to_anchor=(0.5, 1.0), ncol=4, borderaxespad=0.2)
    a.spines[["top", "right"]].set_visible(False)
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3)
    guardar(fig, "lineas")


@figura
def plegado():
    """Imágenes por segundo de una capa 3×3 de 16 → 32 canales en VGA frente a los productos por ciclo."""
    mac = C.mac_capa(480, 640, 16, 32)
    P = np.unique(np.array([9 * pi * po for pi in (1, 2, 4, 8, 16) for po in (1, 2, 4, 8, 16, 32)]))
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    for f, ls in ((100e6, ":"), (200e6, "--"), (300e6, "-")):
        a.plot(P, f * P / mac, ls=ls, marker="o", ms=2.5, color="k", label=f"{coma(f / 1e6)} MHz")
    a.axhline(30, color=G1, lw=0.6)
    a.text(10, 33, "30 imágenes/s", fontsize=7, color=G1)
    for nom, n in C.DSP.items():
        a.axvline(n, color=G2, lw=0.5)
        a.text(n * 1.05, 2e3, nom, rotation=90, fontsize=7, color=G1, va="top")
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("productos por ciclo P = 9·$P_I$·$P_O$")
    a.set_ylabel("imágenes VGA por segundo")
    a.legend(loc="lower right")
    a.spines[["top", "right"]].set_visible(False)
    fig.tight_layout(pad=0.3)
    guardar(fig, "plegado")


@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.3))

    def caja(x, y, w, h, txt, fc="0.92"):
        a.add_patch(Rectangle((x, y), w, h, fc=fc, ec="k", lw=0.6))
        a.text(x + w / 2, y + h / 2, txt, ha="center", va="center", fontsize=7)

    def reg(x, y0, y1, nombre):
        a.plot([x, x], [y0, y1], color="k", lw=2.2)
        a.text(x, y1 + 0.08, nombre, ha="center", fontsize=7)

    caja(0.0, 1.0, 1.1, 1.0, "ventana\n3x3 (33a)\n2 line\nbuffers\n$C_I$·8 bits")
    reg(1.3, 1.0, 2.0, "win")
    caja(1.5, 1.0, 0.8, 1.0, "mux\ncanal\nig")
    caja(1.5, 0.05, 0.8, 0.65, "ROM\nde\npesos")
    caja(0.8, 0.05, 0.5, 0.65, "k,\nig,\nog", "0.8")
    reg(2.5, 0.05, 2.0, "A")
    caja(2.7, 1.0, 1.15, 1.0, "9·$P_I$·$P_O$\nproductos\n9 × 8 bits")
    reg(4.05, 1.0, 2.0, "M")
    caja(4.25, 1.0, 0.85, 1.0, "árbol\nde\nsumas")
    caja(4.25, 0.05, 0.85, 0.65, "ROM b,\nm0,\ndesp")
    reg(5.3, 0.05, 2.0, "S")
    caja(5.5, 1.0, 1.1, 1.0, "acc\n(+ sesgo)", "0.85")
    reg(6.8, 1.0, 2.0, "C")
    caja(7.0, 1.0, 1.0, 1.0, "× m0\n>> desp\nReLU,\nsat.")
    reg(8.2, 1.0, 2.0, "R1–R3")
    caja(8.4, 1.0, 0.85, 1.0, "col\n($C_O$·8)")
    reg(9.45, 1.0, 2.0, "sal")
    for x0, x1 in ((1.1, 1.5), (2.3, 2.7), (3.85, 4.25), (5.1, 5.5), (6.6, 7.0), (8.0, 8.4)):
        flecha(a, x0, 1.5, x1, 1.5)
    flecha(a, 1.9, 0.7, 1.9, 1.0)
    flecha(a, 2.3, 0.38, 3.0, 1.0)
    flecha(a, 5.1, 0.38, 5.75, 1.0)
    flecha(a, 1.3, 0.38, 1.5, 0.38)
    flecha(a, 9.45, 1.5, 9.8, 1.5)
    a.text(9.82, 1.5, "pix_s", va="center", fontsize=7)
    a.text(-0.05, 1.5, "pix_e →", va="center", ha="right", fontsize=7)
    a.set_xlim(-0.9, 10.5)
    a.set_ylim(-0.05, 2.25)
    a.axis("off")
    fig.tight_layout(pad=0.2)
    guardar(fig, "arquitectura")


@figura
def ondas_plegado():
    ondas.dibujar("55a-plegado", PNG / "55-ondas-plegado.png",
                  [("clk", "reloj"), ("p1_val", "bit"), ("act", "bit"), ("k", "analogica"),
                   ("og", "bus"), ("grupo", "bit"), ("c2_val", "bit")], desde=28, hasta=78, formato="d",
                  ancho_in=5.4)


def _mnist_prueba():
    spec = importlib.util.spec_from_file_location("mnist48", C.REPO / "hdl" / "53a-mlp-mnist" / "mnist.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.cargar("test")


@figura
def precision():
    X, y = _mnist_prueba()
    R = M.carga_red()
    pred = M.clasifica(R, X.reshape(-1, 28, 28).astype(np.int64))
    cm = np.zeros((10, 10), int)
    for t, p in zip(y, pred):
        cm[t, p] += 1
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.5), gridspec_kw={"width_ratios": [1.3, 1]})
    err = cm.copy()
    np.fill_diagonal(err, 0)
    a.imshow(err, cmap="Greys", vmin=0, vmax=max(err.max(), 1))
    for i in range(10):
        for j in range(10):
            if cm[i, j] and i != j:
                a.text(j, i, str(cm[i, j]), ha="center", va="center", fontsize=7,
                       color="w" if err[i, j] > err.max() / 2 else "k")
    a.set_xticks(range(10))
    a.set_yticks(range(10))
    a.set_xlabel("clase predicha (red de 8 bits)")
    a.set_ylabel("clase real")
    ac = np.diag(cm) / cm.sum(1)
    b.barh(range(10), 100 * (1 - ac), color=G2, ec="k", lw=0.5)
    b.set_yticks(range(10))
    b.invert_yaxis()
    b.set_xlabel("error por clase (%)")
    b.spines[["top", "right"]].set_visible(False)
    b.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3)
    guardar(fig, "precision")


if __name__ == "__main__":
    for n in (sys.argv[1:] or FIGURAS):
        FIGURAS[n]()
