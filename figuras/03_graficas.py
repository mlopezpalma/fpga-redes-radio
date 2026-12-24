"""Gráficas pequeñas del capítulo 3: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de la evidencia
del banco y de los informes de nextpnr y Vivado (calculos/cap03.py), o del modelo de hdl/03b-sincronizador.
Salida: png/03-g-<nombre>.png.   Uso: python figuras/03_graficas.py [nombre ...]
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

from calculos import cap03 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.75"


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
        if a.get_xscale() == "linear":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"03-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- setup
@grafica
def setup():
    """Los dos lados de la desigualdad de setup en el camino peor de 03a en el K26, frente al periodo."""
    v = C.vivado_camino("03a-segmentado")
    llega = v["scd"] + v["datos"]          # lado izquierdo: retardo de reloj del origen, t_cq, lógica y rutado
    T = np.linspace(2.5, 4.5, 50)
    req = T + v["dcd"] - v["incert"] - v["su"]       # lado derecho
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(T, np.full_like(T, llega), "k", label="llegada: $t_{cq} + t_d$")
    a.plot(T, req, "--", color=G1, label="requerido: $T + \\delta - t_{su}$")
    tmin = llega - v["dcd"] + v["incert"] + v["su"]
    a.fill_between(T, llega, req, where=req >= llega, color="0.88", label="se cumple")
    a.axvline(v["periodo"], color=G2, lw=0.6)
    a.annotate(f"300 MHz: holgura {coma(v['holgura'])} ns", (v["periodo"], llega),
               xytext=(2.55, 4.15), arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.plot([tmin], [llega], "o", ms=3, color="k")
    a.text(tmin + 0.05, llega - 0.35, f"$T_{{min}}$ = {coma(round(tmin, 3))} ns")
    a.set_xlabel("periodo T (ns)")
    a.set_ylabel("tiempo (ns)")
    a.legend(loc="lower right")
    guardar(fig, "setup")


@grafica
def holgura():
    """Holgura frente a la frecuencia para 1, 2 y 4 segmentos en la ECP5: cruza el cero en f_max."""
    f = np.linspace(20, 160, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for S, est in ((1, ":"), (2, "--"), (4, "-")):
        c = C.camino(S)
        s = 1000 / f - c["total"]
        a.plot(f, s, est, color="k", label=f"{S} segmento{'s' if S > 1 else ''}")
        fm = 1000 / c["total"]
        a.plot([fm], [0], "o", ms=3, color="k")
    a.axhline(0, color=G1, lw=0.6)
    a.set_ylim(-20, 25)
    a.set_xlabel("frecuencia de reloj (MHz)")
    a.set_ylabel("holgura s (ns)")
    a.legend(loc="upper right")
    guardar(fig, "holgura")


@grafica
def hold():
    """Holgura de setup y de hold de 03a en el K26 frente al desfase de reloj añadido δ."""
    s = C.vivado_camino("03a-segmentado")["holgura"]
    h = C.vivado_camino("03a-segmentado", "Hold")["holgura"]
    d = np.linspace(-0.3, 0.3, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(d, s + d, "k", label="setup: $s + \\delta$")
    a.plot(d, h - d, "--", color="k", label="hold: $h - \\delta$")
    a.axhline(0, color=G1, lw=0.6)
    lo, hi = -s, h
    if lo < hi:
        a.axvspan(lo, hi, color="0.88", label="cumplen las dos")
    a.set_xlabel("desfase añadido δ (ns)")
    a.set_ylabel("holgura (ns)")
    a.legend(loc="upper center", ncol=3, fontsize=7)
    a.set_ylim(-0.45, 0.55)
    guardar(fig, "hold")


@grafica
def niveles():
    n = np.arange(2, 260)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for k, est, col in ((4, "-", "k"), (6, "--", G1)):
        L = np.ceil(np.log(n) / np.log(k) - 1e-12)
        a.step(n, L, est, where="post", color=col, label=f"LUT de {k} entradas")
    a.set_xscale("log", base=2)
    a.set_xticks([2, 4, 8, 16, 32, 64, 128, 256])
    a.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"{int(v)}"))
    a.set_xlabel("entradas n de la función (AND, OR, XOR de n bits)")
    a.set_ylabel("niveles de LUT")
    a.legend(loc="upper left")
    guardar(fig, "niveles")


# ---------------------------------------------------------------- segmentación
@grafica
def segmentos():
    S = np.linspace(0.8, 12, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for fam, est, et in (("ecp5", "-", "ECP5 (nextpnr)"), ("kria", "--", "K26 (Vivado)")):
        t_ov, t_c = C.ajuste_segmentos(fam)
        col = "k" if fam == "ecp5" else G1
        a.plot(S, 1000 / C.periodo(S, t_ov, t_c), est, color=col, label=et)
        a.plot([1, 2, 4], [C.fmax(s, fam) for s in (1, 2, 4)], "o", ms=3, color=col)
        a.axhline(1000 / t_ov, color=col, lw=0.4, ls=":")
    a.set_yscale("log")
    a.set_ylim(20, 5000)
    a.set_xlabel("segmentos S")
    a.set_ylabel("$f_{max}$ (MHz)")
    a.text(7, 1000 / C.ajuste_segmentos("ecp5")[0] * 1.15, "asíntota $1/t_{ov}$ (ECP5)")
    a.legend(loc="lower right")
    guardar(fig, "segmentos")


@grafica
def latencia():
    S = np.arange(1, 13)
    t_ov, t_c = C.ajuste_segmentos("ecp5")
    T = C.periodo(S, t_ov, t_c)
    fig, (a, b) = panel(2)
    a.plot(S, 1000 / T, "o-", ms=2.5, color="k")
    a.set_xlabel("segmentos S")
    a.set_ylabel("caudal (M muestras/s)")
    b.plot(S, (S + 1) * T, "o-", ms=2.5, color="k", label="(S + 1)·T(S)")
    b.axhline(t_c + t_ov, color=G1, ls="--", lw=0.6, label="sin segmentar: $T_c + t_{ov}$")
    b.set_xlabel("segmentos S")
    b.set_ylabel("latencia (ns)")
    for x in (a, b):
        x.set_xticks([1, 2, 4, 6, 8, 10, 12])
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "latencia")


@grafica
def optimo():
    S = np.linspace(1, 30, 300)
    t_ov, t_c = C.ajuste_segmentos("ecp5")
    s_opt, a0, a_r = C.s_optimo("ecp5")
    at = (a0 + S * a_r) * C.periodo(S, t_ov, t_c)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.plot(S, at / at.min(), "k")
    a.plot([s_opt], [1], "o", ms=3, color="k")
    a.text(s_opt + 0.6, 1.08, f"S* = {coma(round(s_opt, 1))}")
    a.plot([1, 2, 4], [(a0 + s * a_r) * C.periodo(s, t_ov, t_c) / at.min() for s in (1, 2, 4)], "s",
           ms=3, mfc="white", color="k", label="03d, 03c y 03a")
    a.set_ylim(0.8, 4.5)
    a.set_xlabel("segmentos S")
    a.set_ylabel("área × periodo (relativo)")
    a.legend(loc="upper right")
    guardar(fig, "optimo")


# ---------------------------------------------------------------- metaestabilidad
@grafica
def resolucion():
    tau, tw, _ = C.ajuste_k26()
    tau_ps = tau * 1e12
    t = np.linspace(0, 1200, 300)
    fig, (a, b) = panel(2)
    for v0, est in ((1e-1, "-"), (1e-3, "--"), (1e-6, ":")):
        a.semilogy(t, np.minimum(v0 * np.exp(t / tau_ps), 1), est, color="k", label=f"ΔV₀ = 10$^{{{int(round(math.log10(v0)))}}}$ V")
    a.axhline(1, color=G1, lw=0.6)
    a.set_xlabel("t (ps)")
    a.set_ylabel("ΔV (V)")
    a.set_ylim(1e-7, 3)
    a.legend(loc="lower right", fontsize=7)
    d = np.logspace(-25, math.log10(tw / 2), 200)   # s: distancia del dato al flanco
    tr = tau_ps * np.log(tw / 2 / d)
    b.semilogx(d * 1e12, tr, "k")
    b.set_xlabel("|Δ| entre dato y flanco (ps)")
    b.set_ylabel("$t_r$ (ps)")
    guardar(fig, "resolucion")


@grafica
def prob():
    tau, tw, _ = C.ajuste_k26()
    tc = 1 / 300e6
    fig, (a, b) = panel(2)
    x = np.linspace(-tc / 2, tc / 2, 400) * 1e12
    a.plot(x, np.full_like(x, 1 / (tc * 1e12)), "k")
    w = 200  # ventana dibujada (ps), ensanchada para que se vea
    xx = np.linspace(-w / 2, w / 2, 20)
    a.fill_between(xx, 0, 1 / (tc * 1e12), color="0.6")
    a.set_ylim(0, 1.5 / (tc * 1e12))
    a.set_xlabel("instante del cambio respecto al flanco (ps)")
    a.set_ylabel("densidad (1/ps)")
    a.text(-1500, 1.25 / (tc * 1e12), "área = $T_W/T_c$")
    t = np.linspace(0, 3000, 300)
    b.semilogy(t, tw / tc * np.exp(-t * 1e-12 / tau), "k")
    b.set_xlabel("tiempo de resolución t (ps)")
    b.set_ylabel("P(sigue metaestable)")
    guardar(fig, "prob")


@grafica
def mtbf():
    tau, tw, _ = C.ajuste_k26()
    f = C.mtbf_vivado()
    tr = np.linspace(0.5e-9, 8e-9, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for fc, fd, est, et in ((250e6, 75e6, "-", "$f_c$ = 250 MHz, $f_d$ = 75 M/s"),
                            (300e6, 6.76e6, "--", "$f_c$ = 300 MHz, $f_d$ = 6,76 M/s")):
        a.semilogy(tr * 1e9, [C.mtbf(x, tau, tw, fc, fd) / C.ANIO for x in tr], est, color="k", label=et)
    for x in f:
        a.plot(x["tr"] * 1e9, x["anios"], "o", ms=3.5, mfc="white", color="k")
    a.axhline(1, color=G1, lw=0.6)
    a.text(0.6, 3, "1 año")
    a.axhline(C.EDAD_UNIVERSO, color=G1, lw=0.6)
    a.text(0.6, C.EDAD_UNIVERSO * 3, "edad del universo")
    a.set_xlabel("tiempo de resolución $t_r$ (ns)")
    a.set_ylabel("MTBF (años)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "mtbf")


@grafica
def resolucion_n():
    sob = C.sobrecarga_k26()[-1]
    f = np.linspace(100e6, 900e6, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for n, est in ((1, ":"), (2, "-"), (3, "--")):
        a.plot(f / 1e6, n * (1 / f - sob) * 1e9, est, color="k", label=f"N = {n}")
    for x in C.mtbf_vivado():
        a.plot(x["fc"] / 1e6, x["tr"] * 1e9, "o", ms=3.5, mfc="white", color="k")
    a.axhline(0, color=G1, lw=0.6)
    a.set_xlabel("frecuencia del reloj de destino (MHz)")
    a.set_ylabel("$t_r$ (ns)")
    a.legend(loc="upper right")
    guardar(fig, "resolucion_n")


# ---------------------------------------------------------------- cruce de dominios
@grafica
def latencia_sinc():
    lat = C.latencias_pulso()
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.hist(lat, bins=np.linspace(0.5, 2.5, 41), color="0.6", edgecolor="k", lw=0.4)
    a.axvline(1, color="k", ls="--", lw=0.6)
    a.axvline(2, color="k", ls="--", lw=0.6)
    a.set_xlabel("retraso de pulso_b (periodos de clk_b)")
    a.set_ylabel("desfases")
    tope = a.get_ylim()[1]
    a.set_ylim(0, tope * 1.3)
    a.text(1, tope * 1.15, "N − 1", ha="center")
    a.text(2, tope * 1.15, "N", ha="center")
    guardar(fig, "latencia_sinc")


@grafica
def pulso():
    tb = 23_300
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    x = np.linspace(0, 3, 200)
    a.plot(x, np.maximum(0, 1 - x), "k", label="teoría: $1 - \\Delta t/T_B$")
    sep = np.arange(1, 6)
    a.plot(sep * C.SINC.TA / tb, [C.perdida_pares(int(s), tb) for s in sep], "o", ms=3.5, mfc="white",
           color="k", label="modelo de 03b, $T_B$ = 23,3 ns")
    sep2 = np.arange(1, 3)
    a.plot(sep2 * C.SINC.TA / 7300, [C.perdida_pares(int(s), 7300) for s in sep2], "s", ms=3,
           color=G1, label="$T_B$ = 7,3 ns")
    a.set_xlabel("separación de los dos pulsos $\\Delta t/T_B$")
    a.set_ylabel("pares perdidos")
    a.legend(loc="upper right")
    guardar(fig, "pulso")


@grafica
def envio():
    N, ta = C.SINC.N, C.SINC.TA
    tbs = np.array([2_500, 4_100, 5_300, 7_300, 10_100, 15_300, 23_300, 31_100])
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    r = np.linspace(0.2, 3.3, 100)
    a.plot(r, N * (1 + r), "--", color=G1, label="$N(T_A + T_B)$")
    a.plot(r, (N + 1) * (1 + r), "-", color=G1, label="$(N + 1)(T_A + T_B)$")
    for tb in tbs:
        p = C.periodos_envio(int(tb))
        a.plot([tb / ta] * 2, [p.min() / ta, p.max() / ta], "k", lw=1.2)
        a.plot(tb / ta, p.mean() / ta, "o", ms=3, color="k")
    a.set_xlabel("$T_B/T_A$")
    a.set_ylabel("tiempo por dato ($T_A$)")
    a.legend(loc="upper left")
    guardar(fig, "envio")


if __name__ == "__main__":
    for n in sys.argv[1:] or GRAFICAS:
        GRAFICAS[n]()
