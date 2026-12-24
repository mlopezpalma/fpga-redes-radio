"""Figuras grandes del capítulo 52 (Arquitecturas de aceleradores).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Los números salen de calculos/cap52.py, de los ciclos
medidos por el banco de hdl/52a-sistolico (evidencia/trazas/52a-*.json) y de su traza.
Salida: png/47-<nombre>.png.   Uso: python figuras/52_figuras.py [nombre ...]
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

from calculos import cap52 as C  # noqa: E402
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
    fig.savefig(PNG / f"52-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.06",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, w=0.16, h=0.5):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, color="k"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7, "color": color})


# ---------------------------------------------------------------- paralelismo
@figura
def paralelismo():
    fig, ejes = plt.subplots(1, 3, figsize=(5.4, 2.2))
    titulos = ["salida: $P_m$ filas de W,\nla misma x para todas", "pesos: $P_k$ términos de una fila\ny árbol de sumas",
               "datos: $P_b$ vectores x,\nlos mismos pesos"]
    for a, t in zip(ejes, titulos):
        a.set_xlim(0, 4)
        a.set_ylim(0, 4.4)
        a.axis("off")
        a.text(2, 4.05, t, ha="center", va="center", fontsize=7)
    # salida
    a = ejes[0]
    caja(a, 0.1, 1.4, 0.6, 0.5, "x[k]")
    for n in range(3):
        y = 0.5 + 1.0 * n
        caja(a, 1.3, y, 0.7, 0.5, "×+", gris="0.9")
        a.text(1.15, y + 0.62, f"w[{n},k]", fontsize=7)
        flecha(a, 0.7, 1.65, 1.3, y + 0.25)
        flecha(a, 2.0, y + 0.25, 2.6, y + 0.25)
        a.text(2.65, y + 0.25, f"y[{n}]", va="center", fontsize=7)
    a.text(2, 0.05, "1 x y $P_m$ pesos por ciclo", ha="center", fontsize=7)
    # pesos
    a = ejes[1]
    for n in range(4):
        y = 0.4 + 0.8 * n
        caja(a, 0.2, y, 0.8, 0.45, f"w·x[{n}]", gris="0.9", fs=7)
    caja(a, 1.5, 0.75, 0.5, 0.5, "+")
    caja(a, 1.5, 2.35, 0.5, 0.5, "+")
    caja(a, 2.5, 1.55, 0.5, 0.5, "+")
    for n, (yy) in enumerate([0.62, 1.42, 2.22, 3.02]):
        flecha(a, 1.0, yy, 1.5, 1.0 if n < 2 else 2.6)
    flecha(a, 2.0, 1.0, 2.5, 1.8)
    flecha(a, 2.0, 2.6, 2.5, 1.8)
    flecha(a, 3.0, 1.8, 3.4, 1.8)
    a.text(3.45, 1.8, "y", va="center")
    a.text(2, 0.05, "$P_k$ x y $P_k$ pesos; ⌈log₂ $P_k$⌉ sumas", ha="center", fontsize=7)
    # datos
    a = ejes[2]
    caja(a, 0.0, 1.4, 0.85, 0.5, "w[m,k]", fs=7)
    for n in range(3):
        y = 0.5 + 1.0 * n
        caja(a, 1.4, y, 0.7, 0.5, "×+", gris="0.9")
        a.text(1.25, y + 0.62, f"x{n}[k]", fontsize=7)
        flecha(a, 0.85, 1.65, 1.4, y + 0.25)
        flecha(a, 2.1, y + 0.25, 2.7, y + 0.25)
        a.text(2.75, y + 0.25, f"y{n}[m]", va="center", fontsize=7)
    a.text(2, 0.05, "1 peso y $P_b$ x por ciclo", ha="center", fontsize=7)
    guardar(fig, "paralelismo", comas=False)


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 3.3))
    a.set_xlim(0, 10.8)
    a.set_ylim(0, 6.6)
    a.axis("off")
    N = 4
    x0, y0, d = 2.2, 0.6, 1.15
    for i in range(N):
        y = y0 + (N - 1 - i) * d
        # sesgo de la fila i
        for r in range(i):
            registro(a, 1.7 - 0.22 * r, y + 0.2, 0.16, 0.4)
        a.text(0.05, y + 0.4, f"A[{i}][k]", va="center", fontsize=7)
        flecha(a, 0.75, y + 0.4, x0, y + 0.4)
        for j in range(N):
            x = x0 + j * d
            a.add_patch(plt.Rectangle((x, y), 0.8, 0.8, fc="0.92", ec="k", lw=0.7))
            a.text(x + 0.4, y + 0.4, f"{i},{j}", ha="center", va="center", fontsize=7)
            if j < N - 1:
                flecha(a, x + 0.8, y + 0.4, x + d, y + 0.4)
            if i < N - 1:
                flecha(a, x + 0.4, y, x + 0.4, y - d + 0.8)
    for j in range(N):
        x = x0 + j * d
        yt = y0 + (N - 1) * d + 0.8
        for r in range(j):
            registro(a, x + 0.2, yt + 0.25 + 0.2 * r, 0.4, 0.13)
        a.text(x + 0.4, 6.35, f"B[k][{j}]", ha="center", fontsize=7)
        flecha(a, x + 0.4, 6.25, x + 0.4, yt)
    a.text(0.05, 5.6, "sesgo:\nla fila i entra\ni ciclos tarde", fontsize=7)
    # detalle de un PE
    xp = 7.2
    a.add_patch(plt.Rectangle((xp - 0.15, 0.35), 3.7, 4.9, fc="none", ec="k", lw=0.6, ls="--"))
    a.text(xp + 1.7, 4.95, "un PE (i, j)", ha="center", fontsize=7.5)
    a.text(xp, 4.4, "a de la izquierda", fontsize=7)
    registro(a, xp + 0.2, 3.85, 0.5, 0.18)
    a.text(xp + 0.8, 3.86, "a_r →", fontsize=7)
    a.text(xp + 1.9, 4.4, "b de arriba", fontsize=7)
    registro(a, xp + 2.1, 3.85, 0.5, 0.18)
    a.text(xp + 2.65, 3.6, "b_r\n↓ abajo", fontsize=7)
    caja(a, xp + 0.9, 2.95, 1.2, 0.5, "× (DSP)", gris="0.9")
    flecha(a, xp + 0.45, 3.85, xp + 1.2, 3.45)
    flecha(a, xp + 2.35, 3.85, xp + 1.8, 3.45)
    registro(a, xp + 1.25, 2.55, 0.5, 0.18)
    a.text(xp + 1.85, 2.56, "p (2W bits)", fontsize=7)
    caja(a, xp + 0.9, 1.65, 1.2, 0.5, "+", gris="white")
    flecha(a, xp + 1.5, 2.55, xp + 1.5, 2.15)
    registro(a, xp + 0.4, 0.95, 0.9, 0.2)
    registro(a, xp + 1.7, 0.95, 0.9, 0.2)
    a.text(xp + 0.85, 0.6, "acum", ha="center", fontsize=7)
    a.text(xp + 2.15, 0.6, "res → c", ha="center", fontsize=7)
    flecha(a, xp + 1.3, 1.65, xp + 0.85, 1.15)
    flecha(a, xp + 1.7, 1.65, xp + 2.15, 1.15)
    a.plot([xp + 0.4, xp + 0.1, xp + 0.1, xp + 0.9], [1.05, 1.05, 1.9, 1.9], "k", lw=0.6)
    a.text(xp - 0.05, 2.1, "pri: 0", fontsize=7)
    a.text(1.2, 0.1, "gris oscuro = registro; cada PE tiene a_r, b_r, p, acum y res, y las banderas {val, pri, ult}",
           fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- ocupación con varios N
@figura
def ocupacion():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    K = np.arange(1, 129)
    for N, ls in ((4, "-"), (8, "--"), (16, "-."), (32, ":")):
        a.plot(K, C.ocupacion_os(N, K), ls=ls, color="k", label=f"N = {N}")
    a.axhline(1 / 3, color=G2, lw=0.6)
    a.text(70, 0.36, "K = N: U → 1/3", color=G1)
    a.set_xlabel("K de un producto aislado")
    a.set_ylabel("ocupación U")
    a.legend(loc="lower right")
    a.set_title("un producto aislado", fontsize=7)
    for N, m in ((4, "o"), (8, "s")):
        c = C.ciclos_medidos(N)
        k = np.array(c["K"])
        b.plot(k, k / np.array(c["latencia"]), m, ms=3.5, mfc="white", color="k", label=f"medida, N = {N}")
        kk = np.arange(1, 41)
        b.plot(kk, kk / C.M.latencia(N, kk), color="k" if N == 4 else G1, lw=0.7)
        f = C.flujo_medido(N)
        b.plot(40, sum(f["K"]) / f["ciclos"], m, ms=4.5, color="k")
    b.text(37, 0.97, "rellenos: flujos de 24 productos", ha="right", va="center", fontsize=7)
    b.set_xlabel("K")
    b.set_ylabel("K / ciclos medidos")
    b.set_ylim(0, 1.05)
    b.legend(loc="lower right")
    b.set_title("52a: banco frente a fórmula", fontsize=7)
    guardar(fig, "ocupacion")


# ---------------------------------------------------------------- intensidad
@figura
def intensidad():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4))
    B = np.logspace(0, 4, 300)
    for (Mm, K), ls in zip(((10, 64), (128, 784), (1000, 1000), (4096, 4096)), ("-", "--", "-.", ":")):
        a.plot(B, C.i_densa(Mm, K, B), ls=ls, color="k", label=f"{Mm} × {K}")
    a.axhline(C.PI_K26 / C.BETA_K26, color=G2, lw=0.8)
    a.text(1.2, C.PI_K26 / C.BETA_K26 * 1.2, "codo K26", color=G1)
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("lote B")
    a.set_ylabel("I (op/B)")
    a.set_title("capa densa M × K", fontsize=7)
    a.legend(loc="upper left", fontsize=7)
    Cn = 2.0 ** np.arange(0, 10)
    for H, ls in ((7, ":"), (14, "-."), (56, "--"), (224, "-")):
        b.plot(Cn, [C.i_conv(H, H, c, c, 3) for c in Cn], ls=ls, color="k", label=f"{H} × {H}")
    b.axhline(C.PI_K26 / C.BETA_K26, color=G2, lw=0.8)
    b.set_xscale("log", base=2)
    b.set_yscale("log")
    b.set_xlabel("canales C (entrada = salida)")
    b.set_title("convolución 3 × 3", fontsize=7)
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "intensidad")


# ---------------------------------------------------------------- techo
@figura
def roofline():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    I = np.logspace(-0.5, 3.3, 400)
    a.plot(I, C.roofline(I, C.PI_K26, C.BETA_K26) / 1e9, color="k", lw=1.1, label="K26: 1248 DSP a 300 MHz, DDR4")
    a.plot(I, C.roofline(I, C.WP486 * C.PI_K26, C.BETA_K26) / 1e9, color=G1, ls=":",
           label="K26, 1,75 MAC de 8 bits por DSP")
    pe = C.pi_ecp5()
    a.plot(I, C.roofline(I, pe, C.BETA_ECP5) / 1e9, color="k", ls="--",
           label=f"ECP5-25: 28 DSP a {C.f_ecp5() / 1e6:.0f} MHz, SDRAM")
    a.plot(I, C.roofline(I, 2 * 16 * C.F_KRIA, C.BETA_K26) / 1e9, color=G1, ls="-.",
           label="52a (N = 4) en el K26")
    for (nom, (ops, Q)), m in zip(C.capas().items(), "osD^"):
        x = ops / Q
        for q, (pi, beta) in enumerate(((C.PI_K26, C.BETA_K26), (pe, C.BETA_ECP5))):
            a.plot(x, float(C.roofline(x, pi, beta)) / 1e9, m, ms=4, mfc="white", color="k",
                   label=nom if q == 0 else None)
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_ylim(0.05, 4000)
    a.set_xlabel("intensidad I (operaciones por byte de DRAM)")
    a.set_ylabel("10⁹ op/s alcanzables")
    a.legend(loc="lower right", fontsize=7, ncol=2)
    guardar(fig, "roofline")


@figura
def tiling():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    T = np.logspace(0, 3.3, 300)
    for n, ls in ((64, ":"), (256, "-."), (1024, "--"), (8192, "-")):
        t = T[T <= n]
        a.plot(t, C.i_tile(n, t), ls=ls, color="k", label=f"n = {n}")
    cf = C.cifras()
    tmin, tmax = C.PI_K26 / C.BETA_K26, int(cf["t_max_k26"])
    a.axvspan(tmin, tmax, color="0.9")
    a.text(np.sqrt(tmin * tmax), 1.5, "bloques que caben\nen la BRAM y llegan\nal cómputo del K26",
           ha="center", fontsize=7)
    a.axhline(tmin, color=G1, lw=0.6, ls=":")
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("lado del bloque T")
    a.set_ylabel("I (op/B)")
    a.legend(loc="upper left")
    guardar(fig, "tiling")


@figura
def ondas_sistolico():
    ondas.dibujar("52a-sistolico-arranque", PNG / "52-ondas.png",
                  [("clk", "reloj"), ("rst", "bit"), ("ent_val", "bit"), ("ent_pri", "bit"), ("ent_ult", "bit"),
                   ("a_col", "bus"), ("b_fila", "bus"), ("sal_val", "bit")], desde=0, hasta=34)


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre]()
