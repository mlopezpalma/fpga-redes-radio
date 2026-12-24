"""Gráficas pequeñas del capítulo 57: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen
de calculos/cap57.py (evidencia de Vitis HLS, de hls4ml y del banco).
Salida: png/57-g-<nombre>.png.   Uso: python figuras/57_graficas.py [nombre ...]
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

from calculos import cap57 as C  # noqa: E402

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
        if a.get_xscale() == "linear" and not getattr(a, "etiquetas_x", False):
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"57-g-{nombre}.png", dpi=300)
    plt.close(fig)


def miles(v, _=None):
    return f"{v / 1000:g}".replace(".", ",") + " k" if v else "0"


# ---------------------------------------------------------------- capa densa
@grafica
def densa():
    fig, (a, b) = panel()
    capas = ["57a\ncapa 1", "57a\ncapa 2", "53a\ncapa 1", "53a\ncapa 2"]
    n = [64 * 16, 16 * 10, 784 * 32, 32 * 10]
    a.bar(range(4), n, color=["0.3", "0.3", G2, G2], width=0.6)
    a.set_yscale("log")
    a.set_xticks(range(4), capas)
    a.etiquetas_x = True
    a.set_ylabel("productos por inferencia")
    for k, v in enumerate(n):
        a.text(k, v * 1.25, f"{v:,}".replace(",", " "), ha="center", fontsize=7)
    a.set_ylim(50, 1e5)
    # productos frente a neuronas ocultas para 64 entradas y 10 salidas
    m = np.arange(4, 129)
    b.plot(m, 64 * m + 10 * m, "k")
    b.plot([16], [N := 64 * 16 + 160], "ko", ms=4)
    b.annotate(f"57a: {N}", (16, N), (40, 1500), fontsize=7, arrowprops=dict(arrowstyle="-", lw=0.5))
    b.set_xlabel("neuronas ocultas $N_1$")
    b.set_ylabel("productos $N_{in}N_{out}$")
    guardar(fig, "densa")


@grafica
def arbol():
    fig, (a, b) = panel()
    n = np.arange(1, 1025)
    a.step(n, np.ceil(np.log2(n + 1)), "k", where="post")
    for x, et in ((64, "capa 1"), (16, "capa 2"), (784, "53a")):
        y = math.ceil(math.log2(x + 1))
        a.plot([x], [y], "ko", ms=3.5)
        a.annotate(et, (x, y), (x * 1.3, y - 2.2), fontsize=7, arrowprops=dict(arrowstyle="-", lw=0.5))
    a.set_xscale("log", base=2)
    a.set_xlabel("entradas $N_{in}$")
    a.set_ylabel("niveles $D$")
    # árbol de 8 sumandos dibujado
    b.axis("off")
    xs = np.arange(8)
    b.plot(xs, [0] * 8, "ko", ms=3)
    niv = [list(xs)]
    for k in range(3):
        prev = niv[-1]
        nuevo = [(prev[2 * i] + prev[2 * i + 1]) / 2 for i in range(len(prev) // 2)]
        for i, x in enumerate(nuevo):
            b.plot([prev[2 * i], x, prev[2 * i + 1]], [k, k + 1, k], color=G1, lw=0.7)
            b.text(x, k + 1, "+", ha="center", va="center", fontsize=7,
                   bbox=dict(boxstyle="circle,pad=0.15", fc="white", ec="k", lw=0.5))
        niv.append(nuevo)
    b.text(3.5, -0.6, "8 productos", ha="center", fontsize=7)
    b.text(7.6, 1.5, "D = 3\nniveles", fontsize=7)
    b.set_ylim(-0.9, 3.4)
    b.set_xlim(-0.5, 9)
    guardar(fig, "arbol")


@grafica
def csd():
    fig, (a, b) = panel()
    Ws = np.arange(2, 17)
    a.plot(Ws, [C.csd_medio(int(W)) for W in Ws], "ko", ms=3, label="todos los enteros de W bits")
    a.plot(Ws, Ws / 3, color=G1, lw=0.8, label="W/3")
    w51 = []
    d = C.red()
    for W in Ws[2:]:
        q = np.concatenate([C.cuantiza(d["W1"], int(W)).ravel(), C.cuantiza(d["W2"], int(W)).ravel()])
        q = q[q != 0]
        w51.append(np.mean([C.csd(v) for v in q]))
    a.plot(Ws[2:], w51, "s", mfc="white", mec="k", ms=3, label="pesos de 57a")
    a.set_xlabel("bits W")
    a.set_ylabel("dígitos no nulos")
    a.legend(loc="upper left")
    # 7·x = 8x − x : dos dígitos, un restador
    b.axis("off")
    b.text(0.0, 0.85, "binario:  7 = 0111  → 3 dígitos", fontsize=7, transform=b.transAxes)
    b.text(0.0, 0.65, r"con signo: 7 = 100$\bar{1}$  → 2 dígitos", fontsize=7, transform=b.transAxes)
    b.text(0.0, 0.40, "7·x = (x << 3) − x", fontsize=7.5, transform=b.transAxes)
    b.text(0.0, 0.20, "un solo restador, sin multiplicador", fontsize=7, transform=b.transAxes)
    guardar(fig, "csd")


@grafica
def lut():
    fig, (a, b) = panel()
    kap, D, L = C.ajuste_lut()
    x = np.linspace(0, max(D) * 1.1, 10)
    a.plot(x, kap * x, color=G1, lw=0.8, label=f"κ·Σd, κ = {coma(round(kap, 1))}")
    a.plot(D, L, "ko", ms=3.5, label="csynth, R = 1")
    for W, dd, ll in zip(C.W_LUT, D, L):
        a.annotate(f"W={W}", (dd, ll), (dd + 60, ll - 5000), fontsize=7)
    a.yaxis.set_major_formatter(plt.FuncFormatter(miles))
    a.set_xlabel("dígitos no nulos Σd")
    a.set_ylabel("LUT")
    a.legend(loc="upper left")
    Ws = [4, 6, 8, 10, 12, 16]
    lut = [C.BITS[f"bits-w{W}"]["recursos"]["lut"] for W in Ws]
    dsp = [C.BITS[f"bits-w{W}"]["recursos"]["dsp"] for W in Ws]
    b.plot(Ws, np.array(lut) / 1000, "k-o", ms=3, label="LUT (miles)")
    b.plot(Ws, np.array(dsp) / 10, "-s", color=G1, mfc="white", ms=3, label="DSP (decenas)")
    b.set_xlabel("bits W")
    b.legend(loc="upper left")
    guardar(fig, "lut")


@grafica
def ceros():
    fig, (a, b) = panel()
    d = C.red()
    w = np.sort(np.abs(np.concatenate([d["W1"].ravel(), d["W2"].ravel()])))
    F = np.arange(1, len(w) + 1) / len(w)
    a.semilogx(np.maximum(w, 1e-7), 100 * F, "k", lw=0.8)
    for W in (4, 8, 12):
        q2 = 2.0 ** -(W - 3) / 2
        a.axvline(q2, color=G1, ls=":", lw=0.7)
        a.text(q2 * 1.15, 8, f"q/2\nW={W}", fontsize=7)
    a.set_xlim(1e-6, 5)
    a.set_xlabel("|w| (coma flotante)")
    a.set_ylabel("F(|w|) (%)")
    Ws = np.arange(4, 17)
    b.plot(Ws, [100 * C.ceros_medidos(int(W)) for W in Ws], "ko", ms=3, label="pesos nulos en hls4ml")
    b.plot(Ws, [100 * C.ceros_modelo(int(W))[0] for W in Ws], color=G1, label="F(q/2)")
    s = C.ceros_modelo(8)[1]
    b.axhline(100 * s, color="k", ls=":", lw=0.6)
    b.text(4.2, 100 * s - 4, "|w| < 5·10⁻⁶ tras entrenar", fontsize=7)
    b.set_ylim(15, 60)
    b.set_xlabel("bits W")
    b.set_ylabel("pesos nulos (%)")
    b.legend(loc="upper right")
    guardar(fig, "ceros")


@grafica
def productos():
    fig, (a, b) = panel()
    R = np.array(C.R_RES)
    a.plot(R, [C.productos(r) for r in R], "k-", label="productos M(R)")
    a.plot(R, [C.rf("resource", r)["recursos"]["dsp"] for r in R], "ko", ms=3.5, label="DSP medidos")
    a.plot(R, [C.productos(r) / 2 for r in R], ":", color=G1, label="M(R)/2")
    a.set_xscale("log", base=2)
    a.set_yscale("log")
    a.set_xlabel("ReuseFactor R")
    a.legend(loc="lower left")
    a.set_xticks(R, [str(r) for r in R])
    # una MAC del DSP: a·x + (b·x en LUT)
    b.axis("off")
    b.text(0.02, 0.8, "Vitis HLS empareja los productos:", fontsize=7, transform=b.transAxes)
    b.text(0.02, 0.6, r"$p = w_a x_a$   (en LUT)", fontsize=7.5, transform=b.transAxes)
    b.text(0.02, 0.4, r"$s = w_b x_b + p$   (DSP48E2)", fontsize=7.5, transform=b.transAxes)
    b.text(0.02, 0.15, "un DSP por cada dos productos", fontsize=7, transform=b.transAxes)
    guardar(fig, "productos")


@grafica
def ii():
    fig, (a, b) = panel()
    R = np.array(C.R_RES)
    a.plot(R, R, color=G1, lw=0.8, label="II = R")
    a.plot(R, [C.rf("resource", r)["intervalo"] for r in R], "ko", ms=3.5, label="Resource")
    a.plot(C.R_LAT, [C.rf("latency", r)["intervalo"] for r in C.R_LAT], "s", mfc="white", mec="k", ms=3,
           label="Latency")
    l9 = C._j("trazas/57-e9-rf64-latencia.json")
    if l9:
        a.plot([64], [l9["intervalo"]], "D", mfc=G2, mec="k", ms=3.5, label="RTL simulado")
    a.set_xscale("log", base=2)
    a.set_yscale("log", base=2)
    a.set_xticks(C.R_LAT, [str(r) for r in C.R_LAT])
    a.set_yticks([1, 4, 16, 64], ["1", "4", "16", "64"])
    a.set_xlabel("ReuseFactor R")
    a.set_ylabel("II (ciclos)")
    a.legend(loc="upper left")
    # dos capas en dataflow
    b.set_xlim(0, 40)
    b.set_ylim(-0.5, 2.6)
    for k in range(4):
        b.add_patch(plt.Rectangle((k * 8, 1.6), 8, 0.6, fc=G2, ec="k", lw=0.5))
        b.text(k * 8 + 4, 1.9, f"capa 1\nimg {k + 1}", ha="center", va="center", fontsize=7)
        b.add_patch(plt.Rectangle((k * 8 + 10, 0.6), 8, 0.6, fc="white", ec="k", lw=0.5))
        b.text(k * 8 + 14, 0.9, f"capa 2\nimg {k + 1}", ha="center", va="center", fontsize=7)
    b.set_yticks([])
    b.set_xlabel("ciclo (R = 8)")
    b.spines["left"].set_visible(False)
    guardar(fig, "ii")


@grafica
def latencia():
    fig, (a, b) = panel()
    R = np.array([r for r in C.R_RES if r <= 32])
    c = C.c_latencia()
    xs = np.array([1, 32])
    a.plot(xs, 2 * xs + c, color=G1, lw=0.8, label=f"2R + {int(c)}")
    a.plot(R, [C.rf("resource", r)["latencia_ciclos"] for r in R], "ko", ms=3.5, label="Resource")
    a.plot(C.R_LAT[:-1], [C.rf("latency", r)["latencia_ciclos"] for r in C.R_LAT[:-1]], "s", mfc="white",
           mec="k", ms=3, label="Latency")
    a.set_xlabel("ReuseFactor R")
    a.set_ylabel("latencia (ciclos)")
    a.legend(loc="upper left")
    lat_us = [C.rf("resource", r)["latencia_ciclos"] / C.F_MHZ * 1000 for r in C.R_RES]
    cau = [C.F_MHZ / C.rf("resource", r)["intervalo"] for r in C.R_RES]
    b.plot(lat_us, cau, "k-o", ms=3)
    for r, x, y in zip(C.R_RES, lat_us, cau):
        b.annotate(f"R={r}", (x, y), (x * 1.15, y * 1.1), fontsize=7)
    b.set_xscale("log")
    b.set_yscale("log")
    b.set_xlabel("latencia a 200 MHz (ns)")
    b.set_ylabel("inferencias/µs")
    guardar(fig, "latencia")


@grafica
def area():
    fig, (a, b) = panel()
    A0, A1 = C.ajuste_area()
    R = np.array(C.R_RES)
    rr = np.linspace(1.6, 70, 200)
    a.plot(rr, (A0 + A1 * C.N_PROD / rr) / 1000, color=G1, lw=0.8, label="$A_0 + A_1 N/R$")
    a.plot(R, [C.rf("resource", r)["recursos"]["lut"] / 1000 for r in R], "ko", ms=3.5, label="LUT medidas")
    a.axhline(A0 / 1000, color="k", ls=":", lw=0.6)
    a.text(30, A0 / 1000 + 1.2, "$A_0$", fontsize=7)
    a.set_xscale("log", base=2)
    a.set_xticks(R, [str(r) for r in R])
    a.set_xlabel("ReuseFactor R")
    a.set_ylabel("miles de LUT")
    a.legend(loc="upper right")
    x = [C.N_PROD / r for r in R]
    b.plot(x, [C.rf("resource", r)["recursos"]["lut"] / 1000 for r in R], "ko", ms=3.5)
    xs = np.linspace(0, max(x) * 1.05, 10)
    b.plot(xs, (A0 + A1 * xs) / 1000, color=G1, lw=0.8)
    b.set_xlabel("productos por ciclo N/R")
    b.set_ylabel("miles de LUT")
    guardar(fig, "area")


@grafica
def area_tiempo():
    fig, (a, b) = panel()
    A0, A1 = C.ajuste_area()
    R = np.array(C.R_RES)
    at = [C.rf("resource", r)["recursos"]["lut"] * C.rf("resource", r)["intervalo"] / 1000 for r in R]
    rr = np.linspace(2, 64, 100)
    a.plot(rr, (A0 * rr + A1 * C.N_PROD) / 1000, color=G1, lw=0.8, label="$A_0 R + A_1 N$")
    a.plot(R, at, "ko", ms=3.5, label="LUT · II medidos")
    a.fill_between(rr, A1 * C.N_PROD / 1000, (A0 * rr + A1 * C.N_PROD) / 1000, color="0.9")
    a.axhline(A1 * C.N_PROD / 1000, color="k", ls=":", lw=0.6)
    a.text(40, A1 * C.N_PROD / 1000 - 40, "$A_1 N$", fontsize=7)
    a.set_xlabel("ReuseFactor R")
    a.set_ylabel("LUT·ciclo (miles)")
    a.legend(loc="upper left")
    lut = [C.rf("resource", r)["recursos"]["lut"] / 1000 for r in R]
    ii = [C.rf("resource", r)["intervalo"] for r in R]
    b.plot(ii, lut, "k-o", ms=3)
    b.plot(1, C.rf("latency", 1)["recursos"]["lut"] / 1000, "s", mfc="white", mec="k", ms=3.5)
    b.annotate("Latency, R = 1", (1, C.rf("latency", 1)["recursos"]["lut"] / 1000), (3, 25), fontsize=7)
    b.set_xscale("log", base=2)
    b.set_xlabel("II (ciclos por imagen)")
    b.set_ylabel("miles de LUT")
    guardar(fig, "area_tiempo")


@grafica
def apfixed():
    fig, (a, b) = panel()
    x = np.linspace(-4.5, 4.5, 2000)
    for W, est in ((4, "k"), (6, G1)):
        f = W - 3
        q = np.clip(np.floor(x * 2 ** f + 0.5), -(1 << (W - 1)), (1 << (W - 1)) - 1) / 2 ** f
        a.plot(x, q, color=est, lw=0.8, label=f"ap_fixed<{W},3>")
    a.plot(x, x, ":", color=G2, lw=0.6)
    a.set_xlabel("w")
    a.set_ylabel("valor guardado")
    a.legend(loc="upper left")
    W = 8
    f = W - 3
    xx = np.linspace(-0.2, 0.2, 2000)
    qq = np.floor(xx * 2 ** f + 0.5) / 2 ** f
    b.plot(xx, qq, "k", lw=0.8, label="ap_fixed<8,3> (redondeo)")
    b.plot(xx, np.floor(xx * 2 ** f) / 2 ** f, color=G1, lw=0.8, label="truncado")
    b.plot(xx, xx, ":", color=G2, lw=0.6)
    b.set_xlabel("w (cerca de 0)")
    b.legend(loc="upper left")
    guardar(fig, "apfixed")


@grafica
def acumulador():
    fig, (a, b) = panel()
    n = np.arange(1, 1025)
    a.step(n, 1 + 3 + np.ceil(np.log2(n + 1)), "k", where="post", label="$I_x + I_w + D$, $I_x$ = 1")
    a.step(n, 4 + 3 + np.ceil(np.log2(n + 1)), color=G1, where="post", label="$I_x$ = 4")
    a.plot([64], [11], "ko", ms=3.5)
    a.plot([16], [12], "s", mfc="white", mec="k", ms=3.5)
    a.annotate("capa 1: 11", (64, 11), (120, 6), fontsize=7, arrowprops=dict(arrowstyle="-", lw=0.5))
    a.annotate("capa 2: 12", (16, 12), (2, 15), fontsize=7, arrowprops=dict(arrowstyle="-", lw=0.5))
    a.set_xscale("log", base=2)
    a.set_xlabel("entradas $N_{in}$")
    a.set_ylabel("bits enteros $I_{acc}$")
    a.legend(loc="upper left", fontsize=7)
    a.set_ylim(4, 22)
    d = C.red()
    a1, h, z = C.adelante(d)
    datos = [np.abs(a1).max(), np.abs(z).max()]
    lim = [2 ** 10, 2 ** 11]
    b.bar([0, 1], np.log2(datos), color=G2, width=0.5, label="medido (log₂ máx)")
    b.plot([-0.3, 0.3], [10, 10], "k", lw=1)
    b.plot([0.7, 1.3], [11, 11], "k", lw=1, label="cota $I_{acc}-1$")
    b.set_xticks([0, 1], ["capa 1", "capa 2"])
    b.etiquetas_x = True
    b.set_ylabel("log₂ |a| máximo")
    b.legend(loc="upper left", fontsize=7)
    b.set_ylim(0, 15)
    guardar(fig, "acumulador")


@grafica
def error():
    fig, (a, b) = panel()
    Ws = np.arange(4, 17)
    med = [C.EXA["por_bits"][str(W)]["err_z_rms"] for W in Ws]
    pre = [C.error_logits(int(W))[0] for W in Ws]
    a.semilogy(Ws, pre, color=G1, label="ecuación")
    a.semilogy(Ws, med, "ko", ms=3, label="medido (modelo entero)")
    a.set_xlabel("bits W")
    a.set_ylabel("error rms del logit")
    a.legend(loc="upper right")
    W = 6
    d = C.red()
    _, _, z = C.adelante(d)
    b.hist(z.ravel(), bins=60, color=G2)
    b.set_xlabel("logits z (coma flotante)")
    b.set_ylabel("cuenta")
    b.axvspan(-C.error_logits(W)[0] * 3, C.error_logits(W)[0] * 3, color="0.3", alpha=0.6)
    b.text(10, b.get_ylim()[1] * 0.7, "±3σ con W = 6", fontsize=7)
    guardar(fig, "error")


@grafica
def cambio():
    fig, (a, b) = panel()
    m = C.margenes()
    sd = C.error_logits(5)[1]
    xs = np.linspace(0, 12, 300)
    hist, bordes = np.histogram(m, bins=40, range=(0, 12), density=True)
    a.bar(bordes[:-1], hist, width=bordes[1] - bordes[0], align="edge", color=G2, label="margen m")
    from math import erfc
    qq = np.array([0.5 * erfc(x / sd / math.sqrt(2)) for x in xs])
    a.plot(xs, qq * hist.max(), "k", lw=0.8, label="Q(m/σ_Δ), W = 5")
    a.fill_between(xs, 0, np.minimum(qq * hist.max(), np.interp(xs, bordes[:-1], hist)), color="0.3")
    a.set_xlabel("margen entre los dos logits mayores")
    a.legend(loc="upper right")
    Ws = np.arange(4, 13)
    b.plot(Ws, [C.EXA["por_bits"][str(W)]["cambia_clase"] for W in Ws], "ko", ms=3.5, label="medido")
    b.plot(Ws, [C.error_logits(int(W))[2] for W in Ws], color=G1, label="ecuación")
    b.set_xlabel("bits W")
    b.set_ylabel("clases que cambian (de 450)")
    b.legend(loc="upper right")
    guardar(fig, "cambio")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
        print("png/57-g-" + n + ".png")
