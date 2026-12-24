"""Figuras grandes del capítulo 53: arquitectura de 53a-mlp-mnist, pesos de la capa oculta, PTQ frente a QAT,
plegado (latencia, DSP y BRAM), matriz de confusión e imágenes mal clasificadas por la red simulada, y los
diagramas de tiempos de la traza del banco (evidencia/trazas/53a-mlp-imagen.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/48-<nombre>.png.
Uso: python figuras/53_figuras.py [nombre ...]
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

from calculos import cap53 as C  # noqa: E402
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
    fig.savefig(PNG / f"53-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    a.set_xlim(0, 12.6)
    a.set_ylim(0, 6.6)
    a.axis("off")
    a.text(0.0, 5.4, "ent_dato\n8 píxeles", fontsize=7, va="center")
    caja(a, 1.4, 4.9, 1.6, 1.0, "imagen\n98 × 64 bits", gris="0.9", fs=7)
    flecha(a, 1.1, 5.4, 1.4, 5.4)
    caja(a, 1.3, 3.3, 1.8, 1.2, "BRAM: W⁽¹⁾\n3136 × 64 bits\nW⁽²⁾: 64 × 64", gris="0.9", fs=7)
    caja(a, 1.4, 1.6, 1.6, 1.2, "control:\npasada q,\nentrada i", fs=7)
    flecha(a, 2.2, 2.8, 2.2, 3.3)
    a.text(2.3, 2.95, "dirección", fontsize=7)
    registro(a, 3.15, 3.3, 2.6)
    caja(a, 3.45, 4.9, 1.55, 1.0, "byte i mod 8\no h[i]", fs=7)
    flecha(a, 3.33, 5.4, 3.6, 5.4)
    for k, y in enumerate((4.65, 3.9, 3.15, 2.0)):
        lab = "P − 1" if k == 3 else str(k)
        caja(a, 5.8, y, 0.9, 0.55, "×", fs=8)
        registro(a, 6.8, y, 0.55)
        caja(a, 7.2, y, 0.9, 0.55, "+", fs=8)
        registro(a, 8.2, y, 0.55)
        a.text(5.75, y + 0.27, lab, ha="right", va="center", fontsize=7)
        flecha(a, 6.98, y + 0.27, 7.2, y + 0.27)
        a.plot([8.38, 8.55, 8.55, 7.65, 7.65], [y + 0.27, y + 0.27, y - 0.12, y - 0.12, y], "k", lw=0.5)
    a.text(6.95, 2.75, "⋮", fontsize=10, ha="center")
    a.plot([5.0, 5.1, 5.1], [5.4, 5.4, 2.27], "k", lw=0.6)
    a.text(4.95, 2.3, "x difundido\na las P neuronas", fontsize=7, ha="right", va="bottom")
    a.plot([3.33, 4.95], [3.9, 3.9], "k", lw=0.6)
    a.text(4.1, 3.6, "P pesos", fontsize=7, ha="center")
    caja(a, 8.95, 3.0, 1.6, 2.3, "ReLU,\n≫ S1 y\nsaturación\n→ h (32 × 8)\n\no logits z", fs=7)
    flecha(a, 8.55, 4.15, 8.95, 4.15)
    caja(a, 10.9, 3.6, 1.6, 1.1, "argmax\n10 ciclos", fs=7)
    flecha(a, 10.55, 4.15, 10.9, 4.15)
    a.text(11.7, 3.2, "clase, punt", ha="center", fontsize=7)
    for x, tx in ((2.2, "etapa 0\ndirección"), (3.9, "etapas 1 y 2\nlectura, operando"),
                  (6.25, "etapa 3\nproducto"), (7.65, "etapa 4\nsuma"), (9.75, "etapa 5\nescritura")):
        a.text(x, 6.15, tx, ha="center", fontsize=7)
    a.text(6.2, 0.9, "P = 8 MAC: cada pasada calcula 8 neuronas; capa 1: 4 pasadas de 784 ciclos;",
           ha="center", fontsize=7)
    a.text(6.2, 0.4, "capa 2: 2 pasadas de 32 ciclos (6 MAC de la segunda sin trabajo). Gris = registro.",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- pesos de la capa oculta
@figura
def pesos():
    W1 = C.red_float()[0]
    fig, ax = plt.subplots(4, 8, figsize=(5.4, 2.9))
    m = np.max(np.abs(W1))
    for j, a in enumerate(ax.ravel()):
        a.imshow(W1[j].reshape(28, 28), cmap="gray", vmin=-m, vmax=m)
        a.set_xticks([])
        a.set_yticks([])
        a.set_title(str(j), fontsize=7, pad=1)
    fig.tight_layout(pad=0.3, h_pad=0.3, w_pad=0.2)
    fig.savefig(PNG / "53-pesos.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- PTQ frente a QAT
@figura
def ptq_qat():
    bits = [8, 6, 5, 4, 3, 2]
    ptq = [100 * (1 - C.RES["ptq"][str(b)]) for b in bits]
    qat = [100 * (1 - C.RES["qat"][str(b)]) for b in bits]
    fl = 100 * (1 - C.RES["prec_float"])
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), gridspec_kw={"width_ratios": [1.5, 1]})
    a.semilogy(bits, ptq, "o-", ms=3.5, mfc="white", color="k", label="PTQ (cuantificar al final)")
    a.semilogy(bits, qat, "s-", ms=3.5, color="k", label="QAT (6 épocas con la cuantificación)")
    a.axhline(fl, color=G1, ls="--", lw=0.7, label="coma flotante")
    a.set_xlabel("bits de pesos y de h")
    a.set_ylabel("error de prueba (%)")
    a.invert_xaxis()
    a.legend(loc="upper left")
    for bb, ls in ((4, "-"), (3, "--"), (2, ":")):
        cur = [100 * (1 - v) for v in C.RES["curvas_qat"][str(bb)]]
        b.plot(range(1, len(cur) + 1), cur, ls, color="k", marker="o", ms=2.5, label=f"b = {bb}")
        b.plot([0], [100 * (1 - C.RES["ptq"][str(bb)])], "o", ms=3.5, mfc="white", color="k")
    b.set_yscale("log")
    b.set_xlabel("época de QAT (0 = PTQ)")
    b.set_ylabel("error de prueba (%)")
    b.legend(loc="upper right")
    guardar(fig, "ptq-qat")


# ---------------------------------------------------------------- plegado
@figura
def plegado():
    p = np.array([1, 2, 4, 8, 16, 32])
    ev = C.evidencia("53a-mlp-mnist").get("sintesis", {})
    f = ev.get("ecp5", {}).get("fmax_mhz") or 100.0
    lat = [C.ciclos(int(k)) / f for k in p]
    prof = [-(-C.N1 // k) * C.N0 for k in p]
    blq = [C.bloques(8 * k, d) for k, d in zip(p, prof)]
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.2))
    a.loglog(p, lat, "k-o", ms=3)
    for k, l in zip(p, lat):
        a.annotate(f"P = {k}", (k, l), xytext=(4, 3), textcoords="offset points", fontsize=7)
    a.set_xlabel("DSP (= P)")
    a.set_ylabel(f"latencia a {f:.0f} MHz (µs)".replace(".", ","))
    a.set_xticks(p)
    a.set_xticklabels([str(k) for k in p])
    a.set_xlim(0.8, 60)
    b.plot(p, blq, "k-s", ms=3, label="EBR para W⁽¹⁾")
    b.plot(p, p, "--", color=G1, label="DSP")
    b.axhline(56, color=G2, ls=":", lw=0.7)
    b.text(1, 58, "EBR de la ECP5 25K: 56", fontsize=7)
    b.axhline(28, color=G2, ls=":", lw=0.7)
    b.text(1, 30, "multiplicadores 18 × 18: 28", fontsize=7)
    b.set_ylim(0, 66)
    b.set_xscale("log", base=2)
    b.set_xticks(p)
    b.set_xticklabels([str(k) for k in p])
    b.set_xlabel("MAC por ciclo P")
    b.set_ylabel("bloques")
    b.legend(loc="upper left", bbox_to_anchor=(0, 0.42))
    guardar(fig, "plegado")


# ---------------------------------------------------------------- confusión y fallos
@figura
def confusion():
    ev = C.evidencia("53-precision")
    M = np.array(ev["confusion"])
    fig, a = plt.subplots(figsize=(3.6, 3.2))
    off = M.copy()
    np.fill_diagonal(off, 0)
    a.imshow(off, cmap="Greys", vmin=0, vmax=max(off.max(), 1))
    for i in range(10):
        for j in range(10):
            if M[i, j]:
                a.text(j, i, str(M[i, j]), ha="center", va="center", fontsize=7,
                       color="white" if i != j and off[i, j] > 0.6 * off.max() else "k",
                       fontweight="bold" if i == j else "normal")
    a.set_xticks(range(10))
    a.set_yticks(range(10))
    a.set_xlabel("clase que da la red simulada")
    a.set_ylabel("etiqueta")
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / "53-confusion.png", dpi=300)
    plt.close(fig)


@figura
def fallos():
    X, y = C.prueba()
    clase = C.MODELO.inferencia(X)[0]
    mal = np.nonzero(clase != y)[0][:16]
    fig, ax = plt.subplots(2, 8, figsize=(5.4, 1.75))
    for a, k in zip(ax.ravel(), mal):
        a.imshow(X[k].reshape(28, 28), cmap="gray_r")
        a.set_xticks([])
        a.set_yticks([])
        a.set_title(f"{y[k]} → {clase[k]}", fontsize=7, pad=1)
    fig.tight_layout(pad=0.3, h_pad=0.4, w_pad=0.2)
    fig.savefig(PNG / "53-fallos.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_inicio():
    ondas.dibujar("53a-mlp-imagen", PNG / "53-ondas-inicio.png",
                  [("clk", "reloj"), ("ent_val", "bit"), ("listo", "bit"), ("est", "bus"),
                   ("q", "bus"), ("i", "analogica")], desde=88, hasta=118, ancho_in=5.2, formato="d")


@figura
def ondas_fin():
    d = __import__("json").loads((ondas.TRAZAS / "53a-mlp-imagen.json").read_text())
    k = d["datos"]["val_sal"].index(1)
    ondas.dibujar("53a-mlp-imagen", PNG / "53-ondas-fin.png",
                  [("clk", "reloj"), ("est", "bus"), ("q", "bus"), ("i", "bus"), ("fin", "bit"),
                   ("val_sal", "bit"), ("clase", "bus")], desde=k - 20, hasta=k + 4, ancho_in=5.2, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
