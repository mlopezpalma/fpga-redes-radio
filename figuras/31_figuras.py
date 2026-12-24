"""Figuras grandes del capítulo 31: respuesta medida del peine, reverberación de Schroeder, espectrograma de la
cuerda, rasgos del clasificador, arquitecturas y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/31a-eco-arranque.json, 31b-karplus-arranque.json y 31c-clasificador-cierre.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/26-<nombre>.png.
Uso: python figuras/31_figuras.py [nombre ...]
"""
import math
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

from calculos import cap31 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
FS = C.FS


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
    fig.savefig(PNG / f"31-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


def linea(a, xs, ys):
    a.plot(xs, ys, "k", lw=0.7)


# ---------------------------------------------------------------- peine medido en el modelo de 31a
@figura
def peine_medido():
    D, n = 16, 1 << 16
    w = np.linspace(0, np.pi, n // 2 + 1)
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    for g, est in ((0.3, ":"), (0.6, "--"), (0.9, "-."), (0.99, "-")):
        h = np.array(C.ECO.eco([16384] + [0] * (n - 1), D, C.ECO.q15(g))) / 16384
        H = 20 * np.log10(np.abs(np.fft.rfft(h)) + 1e-12)
        sel = w <= 2.5 * 2 * np.pi / D
        a.plot(w[sel] / np.pi, H[sel], "k", ls=est, lw=0.7, label=f"g = {coma(g)}")
        a.plot([0], [20 * math.log10(1 / (1 - g))], "o", color=G1, ms=3)
        a.plot([np.pi / D / np.pi], [20 * math.log10(1 / (1 + g))], "s", color=G1, ms=3)
    a.set_xlabel("ω/π  (D = 16)")
    a.set_ylabel("|H| (dB)")
    a.set_ylim(-10, 45)
    a.legend(loc="lower center", ncol=4, bbox_to_anchor=(0.5, 1.0))
    guardar(fig, "peine-medido")


# ---------------------------------------------------------------- reverberación
@figura
def reverb():
    h = C.reverb()
    t = np.arange(len(h)) / FS
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.4, 3.2))
    sel = t < 0.3
    a.plot(t[sel] * 1000, h[sel] / 8192, "k", lw=0.3)
    a.set_xlabel("t (ms)")
    a.set_ylabel("h[n] / impulso")
    for D in C.PEINES:
        a.axvline(D / FS * 1000, color=G2, lw=0.5, ls=":")
    # densidad de ecos: muestras no nulas por cada 10 ms, con y sin los pasa todo
    solo = np.zeros(len(h))
    peines = [C.ECO.Eco(16, 12) for _ in C.PEINES]
    gs = [C.ECO.q15(C.g_peine(D, C.sala()[2])) for D in C.PEINES]
    for k in range(int(0.3 * FS)):
        solo[k] = sum(p.muestra(8192 if k == 0 else 0, D, g) for p, D, g in zip(peines, C.PEINES, gs)) >> 2
    v = int(0.01 * FS)
    tt = np.arange(0, int(0.3 * FS) - v, v)
    b.plot((tt + v / 2) / FS * 1000, [np.count_nonzero(h[i:i + v]) / 10 for i in tt], "k", label="peines y pasa todo")
    b.plot((tt + v / 2) / FS * 1000, [np.count_nonzero(solo[i:i + v]) / 10 for i in tt], color=G1, ls="--",
           label="solo los cuatro peines")
    b.set_xlabel("t (ms)")
    b.set_ylabel("ecos por ms")
    b.legend(loc="center right")
    guardar(fig, "reverb")


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_eco():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 5.0)
    a.axis("off")
    a.text(0.0, 3.6, "x[n]", va="center")
    flecha(a, 0.6, 3.6, 7.6, 3.6)
    registro(a, 1.2, 3.3, 0.6)
    a.text(1.3, 4.05, "xr", ha="center", fontsize=7)
    caja(a, 0.3, 0.6, 2.0, 1.2, "wp − d\n(dirección)", fs=7)
    caja(a, 2.9, 0.4, 2.3, 1.6, "BRAM\n2ᴬᵂ × W\nlínea de retardo", gris="0.9", fs=7)
    flecha(a, 2.3, 1.2, 2.9, 1.2)
    registro(a, 5.3, 0.6, 1.2)
    a.text(5.4, 0.25, "q = y[n−d]", ha="center", fontsize=7)
    caja(a, 5.9, 0.6, 1.2, 1.2, "× g\nDSP", fs=7)
    flecha(a, 5.48, 1.2, 5.9, 1.2)
    registro(a, 7.25, 0.6, 1.2)
    a.text(7.35, 0.25, "p", ha="center", fontsize=7)
    caja(a, 7.6, 2.6, 2.4, 1.8, "redondeo\n+ x[n]\nsatura", fs=7)
    linea(a, [7.43, 8.8, 8.8], [1.2, 1.2, 2.6])
    registro(a, 10.15, 3.2, 0.8)
    flecha(a, 10.0, 3.6, 10.15, 3.6)
    flecha(a, 10.33, 3.6, 11.0, 3.6)
    a.text(11.05, 3.6, "y[n]", va="center")
    linea(a, [10.6, 10.6, 4.05, 4.05], [3.6, 2.4, 2.4, 2.0])
    a.text(6.3, 2.05, "escribe y[n] en wp; wp + 1", fontsize=7, ha="center")
    for x, tx in ((1.6, "etapa 0: lee"), (6.5, "etapa 1: producto"), (8.8, "etapa 2: suma")):
        a.text(x, 4.75, tx, ha="center", fontsize=7)
    guardar(fig, "arquitectura-eco", comas=False)


@figura
def arquitectura_red():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 5.4)
    a.axis("off")
    a.text(0.0, 3.0, "x[n]", va="center")
    caja(a, 0.8, 3.9, 2.1, 0.8, "A += |x|", fs=7)
    caja(a, 0.8, 2.95, 2.1, 0.8, "D += |x − x′|", fs=7)
    caja(a, 0.8, 2.0, 2.1, 0.8, "Z += cambio\nde signo", fs=7)
    caja(a, 0.8, 1.05, 2.1, 0.8, "M = max |x|", fs=7)
    for y in (4.3, 3.35, 2.4, 1.45):
        flecha(a, 0.55, 3.0, 0.8, y)
    registro(a, 3.05, 1.05, 3.65)
    a.text(3.15, 0.6, "fin de trama\n(2ᴸᴺ muestras)", ha="center", fontsize=7)
    caja(a, 3.5, 1.6, 2.0, 2.6, "log₂ de\nMitchell\n(prioridad\n+ desplaza)\n→ f₀ … f₃", fs=7)
    flecha(a, 3.23, 2.9, 3.5, 2.9)
    registro(a, 5.65, 1.6, 2.6)
    flecha(a, 5.83, 2.9, 6.4, 2.9)
    caja(a, 6.4, 1.3, 2.6, 3.2, "MAC de 8 × 10 bits\nsuma = b o acc\n+ w · entrada\n\nROM: w1, b1,\nw2, b2", gris="0.9", fs=7)
    caja(a, 9.5, 3.0, 2.2, 1.4, "h[0..7]\nReLU, >> S1,\n≤ 255", fs=7)
    caja(a, 9.5, 1.0, 2.2, 1.4, "argmax de\n4 logits\n→ clase", fs=7)
    flecha(a, 9.0, 3.4, 9.5, 3.7)
    flecha(a, 9.0, 2.2, 9.5, 1.7)
    linea(a, [10.6, 10.6, 7.7, 7.7], [4.4, 4.95, 4.95, 4.5])
    a.text(9.15, 5.05, "capa 2 lee h", ha="center", fontsize=7)
    a.text(6.2, 0.35, "un producto por ciclo: 32 de la capa 1 y 32 de la capa 2", ha="center", fontsize=7)
    guardar(fig, "arquitectura-red", comas=False)


# ---------------------------------------------------------------- cuerda
@figura
def karplus_espectrograma():
    y = C.nota()
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4), gridspec_kw={"width_ratios": [1.5, 1]})
    v, s = 2048, 512
    win = np.hanning(v)
    cols = [20 * np.log10(np.abs(np.fft.rfft(y[i:i + v] * win)) + 1e-3) for i in range(0, len(y) - v, s)]
    S = np.array(cols).T
    f = np.fft.rfftfreq(v, 1 / FS)
    sel = f < 8000
    a.imshow(S[sel], origin="lower", aspect="auto", cmap="Greys", vmin=S.max() - 90, vmax=S.max(),
             extent=[0, len(y) / FS, 0, 8])
    a.set_xlabel("t (s)")
    a.set_ylabel("f (kHz)")
    for k, est in ((1, "-"), (5, "--"), (10, ":")):
        tau, ts, amp = C.decaimiento_medido(k)
        b.plot(ts, amp - amp[0], "k", ls=est, lw=0.8, label=f"k = {k}")
        b.plot(ts, -20 / math.log(10) * ts / C.tau_armonico(k) + (ts[0] / C.tau_armonico(k)) * 20 / math.log(10),
               color=G1, lw=0.5)
    b.set_ylim(-70, 5)
    b.set_xlabel("t (s)")
    b.set_ylabel("armónico k (dB)")
    b.legend(loc="upper right")
    guardar(fig, "karplus-espectrograma")


# ---------------------------------------------------------------- rasgos
@figura
def rasgos_clases():
    X, y = C.prueba()
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.5))
    marcas = [("x", "0.6"), ("o", "k"), ("^", "0.35"), ("s", "0.15")]
    for c, nom in enumerate(C.CLA.CLASES):
        m, col = marcas[c]
        s = X[y == c][:150]
        kw = {"facecolors": "none", "edgecolors": col} if m != "x" else {"c": col}
        a.scatter(s[:, 1] / 8, s[:, 2], marker=m, s=6, lw=0.5, label=nom, **kw)
        b.scatter(s[:, 0] / 8, s[:, 3] / 8, marker=m, s=6, lw=0.5, label=nom, **kw)
    a.set_xlabel("f₁/8 = log₂(D/A) (octavas)")
    a.set_ylabel("f₂ = Z/2")
    b.set_xlabel("f₀/8 = log₂ A (octavas)")
    b.set_ylabel("f₃/8 = log₂ cresta (oct.)")
    a.legend(loc="upper left", fontsize=7, handletextpad=0.2)
    guardar(fig, "rasgos-clases")


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_eco():
    ondas.dibujar("31a-eco-arranque", PNG / "31-ondas-eco.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("x", "bus"), ("wp", "bus"), ("q", "bus"),
                   ("val_sal", "bit"), ("y", "bus")], desde=0, hasta=30, ancho_in=5.4, formato="d")


@figura
def ondas_karplus():
    ondas.dibujar("31b-karplus-arranque", PNG / "31-ondas-karplus.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("pulsa", "bit"), ("exc", "bit"), ("val_sal", "bit"),
                   ("y", "analogica")], desde=0, hasta=40, ancho_in=5.4)


@figura
def ondas_red():
    ondas.dibujar("31c-clasificador-cierre", PNG / "31-ondas-red.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("cierra", "bit"), ("est", "bus"), ("o", "bus"),
                   ("acc", "analogica"), ("val_sal", "bit"), ("clase", "bus")], desde=0, hasta=74, ancho_in=5.4,
                  formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
