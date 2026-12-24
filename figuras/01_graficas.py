"""Gráficas pequeñas del capítulo 1: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap01.py (datos con fuente, hipótesis del ejemplo y medidas) y del modelo de hdl/01a-contador-led.
Salida: png/01-g-<nombre>.png.   Uso: python figuras/01_graficas.py [nombre ...]
"""
import importlib.util
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.dont_write_bytecode = True

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap01 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
REPO = Path(__file__).resolve().parents[1]
_spec = importlib.util.spec_from_file_location("modelo_01a", REPO / "hdl" / "01a-contador-led" / "modelo.py")
M = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(M)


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
        for eje, escala in ((a.xaxis, a.get_xscale()), (a.yaxis, a.get_yscale())):
            if escala == "linear" and not getattr(eje, "categorica", False):
                eje.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"01-g-{nombre}.png", dpi=300)
    plt.close(fig)


def potencias(a, eje="x"):
    f = plt.FuncFormatter(lambda v, _: f"10$^{{{int(round(np.log10(v)))}}}$" if v > 0 else "0")
    (a.xaxis if eje == "x" else a.yaxis).set_major_formatter(f)


# ---------------------------------------------------------------- tiempo en la CPU
@grafica
def t_cpu():
    n = np.logspace(0, 6, 50)
    fig, (a, b) = panel(2)
    for nins, est, et in ((C.TAPS, "-", "FIR, 64 MAC"), (2, "--", "a·x + b, 2 op")):
        a.loglog(n, C.t_cpu(n, nins) * 1e6, est, color="k", label=et)
    a.set_xlabel("muestras N")
    a.set_ylabel("T (µs), un núcleo")
    a.legend()
    ipc = np.linspace(0.25, 4, 50)
    for nuc, col in ((1, "k"), (4, G1)):
        b.plot(ipc, 1e3 / (C.t_cpu(1, C.TAPS, ipc=ipc, nucleos=nuc) * 1e9), color=col, label=f"{nuc} núcleo{'s' if nuc > 1 else ''}")
    b.set_xlabel("IPC (instrucciones por ciclo)")
    b.set_ylabel("FIR: MS/s")
    b.legend()
    guardar(fig, "t-cpu")


@grafica
def t_fpga():
    n = np.logspace(0, 4, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.loglog(n, C.t_cpu(n, C.TAPS, nucleos=C.NUCLEOS) * 1e9, color=G1, label="CPU: 4 núcleos, IPC = 1")
    a.loglog(n, C.t_fpga(n) * 1e9, color="k", label="FPGA: L = 8, P = 1")
    a.axhline(8 / C.F_FPGA * 1e9, color=G2, ls=":", lw=0.7)
    a.text(1.2, 8 / C.F_FPGA * 1e9 * 0.45, "latencia L/f", color=G1)
    a.set_xlabel("muestras N")
    a.set_ylabel("T (ns)")
    a.legend(loc="lower right")
    guardar(fig, "t-fpga")


@grafica
def ganancia():
    dsp = np.arange(1, 1400)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for f, est in ((100e6, ":"), (300e6, "-"), (500e6, "--")):
        s = dsp * f / (C.IPC * C.NUCLEOS * C.F_CPU)
        a.loglog(dsp, s, est, color="k", label=f"f = {f / 1e6:.0f} MHz")
    a.axhline(1, color=G2, lw=0.7)
    a.axvline(C.K26_DSP, color=G1, lw=0.7, ls="-.")
    a.text(C.K26_DSP * 0.92, 0.06, "DSP del K26", ha="right", color=G1)
    a.axvline(C.TN9K_MULT, color=G1, lw=0.7, ls="-.")
    a.text(C.TN9K_MULT * 1.1, 0.06, "Tang Nano 9K", color=G1)
    a.set_xlabel("multiplicadores trabajando a la vez (P·n)")
    a.set_ylabel("ganancia S")
    a.legend(loc="upper left")
    guardar(fig, "ganancia")


@grafica
def segmentacion():
    L = np.arange(1, 41)
    f, lat = C.segmentado(L)
    fig, (a, b) = panel(2)
    a.plot(L, f / 1e6, "k")
    a.axhline(1 / C.T_REG / 1e6, color=G1, ls=":", lw=0.7)
    a.text(40, 1 / C.T_REG / 1e6 * 0.92, "$1/t_{reg}$", ha="right", va="top", color=G1)
    a.set_xlabel("etapas L")
    a.set_ylabel("f (MHz) = caudal (MS/s)")
    b.plot(L, lat * 1e9, "k")
    b.axhline(C.T_LOG * 1e9, color=G1, ls=":", lw=0.7)
    b.text(40, C.T_LOG * 1e9 + 0.5, "$t_{log}$", ha="right", color=G1)
    b.set_xlabel("etapas L")
    b.set_ylabel("latencia (ns)")
    b.set_ylim(0, 32)
    guardar(fig, "segmentacion")


@grafica
def little():
    L = 8
    fig, (a, b) = panel(2, gridspec_kw={"width_ratios": [1.5, 1]})
    for m in range(14):
        a.plot([m, m + L], [m, m], color="k", lw=1.2)
    t0 = 10
    a.axvline(t0, color=G1, ls=":", lw=0.7)
    dentro = [m for m in range(14) if m <= t0 < m + L]
    a.plot([t0] * len(dentro), dentro, "o", ms=2.5, color="k")
    a.set_xlabel("ciclo")
    a.set_ylabel("muestra m")
    a.yaxis.set_major_locator(plt.MultipleLocator(4))
    a.set_title(f"en el ciclo {t0} hay {len(dentro)} muestras dentro", fontsize=7)
    t = np.arange(0, 30)
    b.step(t, [sum(1 for m in range(100) if m <= x < m + L) for x in t], where="post", color="k")
    b.axhline(L, color=G1, ls=":", lw=0.7)
    b.set_xlabel("ciclo")
    b.set_ylabel("muestras en vuelo")
    b.set_ylim(0, 10)
    guardar(fig, "little")


@grafica
def potencia():
    x = np.linspace(0.2, 1.5, 100)
    fig, (a, b) = panel(2)
    a.plot(x, x, "k", label="V fija")
    a.plot(x, x ** 3, "--", color="k", label="V ∝ f")
    a.set_xlabel("f / f₀")
    a.set_ylabel("P / P₀")
    a.legend()
    b.plot(x, np.ones_like(x), "k", label="V fija")
    b.plot(x, x ** 2, "--", color="k", label="V ∝ f")
    b.set_xlabel("f / f₀")
    b.set_ylabel("energía por operación / E₀")
    b.legend()
    guardar(fig, "potencia")


@grafica
def energia():
    e = np.logspace(-2, 1, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.loglog(e, C.energia_cpu(e), color="k", label="CPU, s = 1")
    a.loglog(e, C.energia_cpu(e, 8), "--", color="k", label="CPU, s = 8 carriles")
    a.loglog(e, C.energia_fpga(e), color=G1, label="FPGA, $14\\,E_{op}$")
    for k, dx in (("suma 32 bits", 4), ("producto 8 bits", 4), ("producto CF 32 bits", -80)):
        v = C.HOROWITZ[k]
        a.plot(v, C.energia_fpga(v), "o", ms=2.5, color=G1)
        a.annotate(k, (v, C.energia_fpga(v)), xytext=(dx, -9), textcoords="offset points",
                   fontsize=7, color=G1)
    a.set_xlabel("energía de la operación $E_{op}$ (pJ)")
    a.set_ylabel("pJ por operación")
    a.legend(loc="upper left")
    guardar(fig, "energia")


@grafica
def amdahl():
    p = np.linspace(0, 0.999, 300)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for s, est in ((10, ":"), (100, "--"), (np.inf, "-")):
        a.semilogy(p, C.amdahl(p, s), est, color="k", label=f"s = {'∞' if s == np.inf else s}")
    a.plot(0.9, C.amdahl(0.9, 50), "o", ms=3, color=G1)
    a.annotate("p = 0,9, s = 50", (0.9, C.amdahl(0.9, 50)), xytext=(-70, 8), textcoords="offset points", color=G1)
    a.set_xlabel("fracción acelerable p")
    a.set_ylabel("ganancia total S")
    a.legend(loc="upper left")
    guardar(fig, "amdahl")


@grafica
def amdahl_com():
    s = np.logspace(0, 3, 200)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for c, est in ((0, "-"), (0.01, "--"), (0.05, ":")):
        a.semilogx(s, C.amdahl(0.9, s, c), est, color="k", label=f"c = {coma(c)}")
        a.axhline(1 / (0.1 + c), color=G2, lw=0.5)
    a.set_xlabel("aceleración del trozo s")
    a.set_ylabel("S (p = 0,9)")
    a.legend(loc="upper left")
    guardar(fig, "amdahl-com")


@grafica
def intensidad():
    n = np.array([16, 64, 256, 1024])
    fig, (a, b) = panel(2)
    nombres = ["a·x + b", "FIR 64", "matrices\nn = 256"]
    vals = [0.5, 2 * C.TAPS / 4, 2 * 256 / 3]
    a.bar(range(3), vals, color=[G2, G1, "k"], width=0.6)
    a.set_yscale("log")
    a.set_xticks(range(3), nombres)
    a.xaxis.categorica = True
    a.set_ylabel("I (op/B)")
    b.loglog(n, 2 * n / 3, "o-", color="k", ms=2.5)
    b.set_xlabel("n (matriz n × n, 8 bits)")
    b.set_ylabel("I = 2n/3 (op/B)")
    guardar(fig, "intensidad")


@grafica
def roofline():
    I = np.logspace(-2, 3, 300)
    pi = 2 * C.K26_DSP * C.F_FPGA / 1e9
    beta = C.K26_DDR_BITS / 8 * C.K26_DDR_MTS * 1e6 / 1e9
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    a.loglog(I, C.roofline(I, pi, beta), "k")
    a.loglog(I, beta * I, ":", color=G2, lw=0.7)
    a.axhline(pi, color=G2, ls=":", lw=0.7)
    ic = pi / beta
    a.axvline(ic, color=G1, ls="--", lw=0.6)
    a.text(ic * 1.15, 3, "codo I* = π/β", color=G1)
    a.text(0.02, beta * 0.03 * 2.2, "β·I", color=G1)
    a.text(300, pi * 1.2, "π", color=G1)
    a.set_ylim(0.1, 3000)
    a.set_xlabel("intensidad I (op/B)")
    a.set_ylabel("10⁹ op/s (K26)")
    guardar(fig, "roofline")


@grafica
def pico():
    f = np.linspace(20, 500, 100)
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    for n, est, et in ((C.K26_DSP, "-", "K26, 1248 DSP"), (C.TN9K_MULT, "--", "Tang Nano 9K, 20 mult.")):
        a.semilogy(f, 2 * n * f * 1e6 / 1e9, est, color="k", label=et)
    a.axhline(C.cpu_medida()["gflops_f32_matmul"], color=G1, ls=":", lw=0.8, label="i7-11700KF medido (CF 32)")
    a.set_xlabel("frecuencia de los multiplicadores (MHz)")
    a.set_ylabel("π (10⁹ op/s)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "pico")


@grafica
def parpadeo():
    N = 4
    k = np.arange(0, 40)
    fig, (a, b) = panel(2)
    a.step(k, k % (1 << N), where="post", color=G1, label="cuenta (N = 4)")
    a.step(k, 15 * ((k % (1 << N)) >> (N - 1)), where="post", color="k", label="bit N − 1 (×15)")
    a.set_xlabel("ciclo")
    a.set_ylim(-1, 24)
    a.legend(loc="upper left", ncol=2, fontsize=7)
    n = np.arange(16, 31)
    b.semilogy(n, C.TN9K_MHZ * 1e6 / 2.0 ** n, "o-", color="k", ms=2)
    b.plot(25, C.TN9K_MHZ * 1e6 / 2 ** 25, "o", ms=5, mfc="none", color="k")
    b.set_xlabel("bits del contador N")
    b.set_ylabel("f de parpadeo (Hz), 27 MHz")
    guardar(fig, "parpadeo")


@grafica
def pwm():
    W = 4
    fig, (a, b) = panel(2)
    k = np.arange(0, 48)
    for bri, base, est in ((4, 0, "k"), (12, 1.5, "k")):
        v = ((k % 16) < bri).astype(float)
        a.step(k, base + v, where="post", color=est)
        a.axhline(base + bri / 16, color=G1, ls=":", lw=0.8)
        a.text(48.5, base + bri / 16, f"D = {bri}/16", va="center", fontsize=7)
    a.set_yticks([])
    a.set_xlabel("ciclo")
    a.set_xlim(0, 58)
    out = M.salidas(1 << 12)
    r = np.array([o[1] for o in out]).reshape(-1, 16).mean(axis=1)
    t = np.arange(len(r)) * 16
    b.step(t, r, where="post", color="k", label="medido en el modelo")
    bri = [M.brillo(x, 12, 4) / 16 for x in t]
    b.plot(t, bri, ":", color=G1, label="b/2ᵂ")
    b.set_xlabel("ciclo (N = 12, W = 4)")
    b.set_ylabel("ciclo de trabajo D")
    b.legend(loc="upper left", fontsize=7)
    b.set_ylim(0, 1.25)
    guardar(fig, "pwm")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre]()
