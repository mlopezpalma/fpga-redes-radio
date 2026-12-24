"""Gráficas pequeñas del capítulo 32: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap32.py (que importa los modelos de hdl/32a-vga-timing, hdl/32b-tmds y hdl/32c-dvi-patron).
Salida: png/32-g-<nombre>.png.   Uso: python figuras/32_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap32 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
MODOS = ["640x480@60", "800x600@60", "1280x720@60", "1920x1080@60"]
CORTO = ["640×480", "800×600", "1280×720", "1920×1080"]
CAT = ["640\n×480", "800\n×600", "1280\n×720", "1920\n×1080"]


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
        if a.get_xscale() == "linear" and a.get_gid() != "cat":
            a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
        if a.get_yscale() == "linear":
            a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"32-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def pixel():
    fig, (a, b) = panel()
    m = [C.modo(n) for n in MODOS]
    tot = np.array([x["ht"] * x["vt"] for x in m]) / 1e6
    f = np.array([x["mhz"] for x in m])
    xs = np.linspace(0, 2.7, 50)
    a.axhspan(25, 165, color="0.9")
    a.plot(xs, 60 * xs, "k-", lw=0.7)
    a.plot(tot, f, "ko", ms=3)
    for t, ff, n in zip(tot, f, CORTO):
        a.text(t + 0.06, ff - 9, n, fontsize=7)
    a.text(0.05, 150, "ventana de un enlace DVI", fontsize=7)
    a.set_xlabel("$H_{tot}\\,V_{tot}$ (millones de píxeles)")
    a.set_ylabel("$f_{pix}$ (MHz)")
    a.set_xlim(0, 2.9)
    a.set_ylim(0, 175)
    fv = [x["fv"] for x in m]
    b.bar(range(4), fv, color=G2, ec="k", lw=0.5, width=0.6)
    b.set_ylim(59.5, 60.5)
    b.axhline(60, color="k", lw=0.5, ls="--")
    b.set_xticks(range(4))
    b.set_xticklabels(CAT, fontsize=7)
    b.set_gid("cat")
    b.set_ylabel("$f_v = f_{pix}/(H_{tot}V_{tot})$ (Hz)")
    guardar(fig, "pixel")


@grafica
def eficiencia():
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.2, 1]})
    m = C.modo("640x480@60")
    a.add_patch(plt.Rectangle((0, 0), m["ht"], m["vt"], fc="0.85", ec="k", lw=0.6))
    a.add_patch(plt.Rectangle((0, 0), m["ha"], m["va"], fc="white", ec="k", lw=0.6))
    a.add_patch(plt.Rectangle((656, 0), 96, m["vt"], fc="0.55", ec="none"))
    a.add_patch(plt.Rectangle((0, 490), m["ht"], 2, fc="0.2", ec="none"))
    a.text(320, 240, "640 × 480\nactivos", ha="center", va="center", fontsize=7)
    a.text(704, 250, "hsync", rotation=90, ha="center", va="center", fontsize=7, color="white")
    a.text(400, 508, "vsync (2 líneas)", ha="center", fontsize=7)
    a.set_xlim(0, m["ht"])
    a.set_ylim(m["vt"], 0)
    a.set_xlabel("píxel de la línea (0 a 799)")
    a.set_ylabel("línea (0 a 524)")
    eta = [100 * C.modo(n)["eta"] for n in MODOS]
    b.bar(range(4), eta, color=G2, ec="k", lw=0.5, width=0.6)
    for i, e in enumerate(eta):
        b.text(i, e + 2, coma(round(e, 1)), ha="center", fontsize=7)
    b.set_xticks(range(4))
    b.set_xticklabels(CAT, fontsize=7)
    b.set_gid("cat")
    b.set_ylim(0, 100)
    b.set_ylabel("η (%)")
    guardar(fig, "eficiencia")


@grafica
def dac():
    fig, (a, b) = panel()
    _, rs = C.dac_vga(4)
    cod = np.arange(16)
    a.step(cod, C.v_dac(cod, rs), "k", where="mid", lw=0.9, label="ideal")
    rng = np.random.default_rng(27)
    peor, vpeor = -1, None
    for _ in range(1000):
        r = [x * (1 + rng.uniform(-0.05, 0.05)) for x in rs]
        v = C.v_dac(cod, r)
        d = np.max(np.abs(np.diff(v) / (0.7 / 15) - 1))
        if d > peor:
            peor, vpeor = d, v
    a.step(cod, vpeor, color=G1, where="mid", ls="--", lw=0.9, label="peor de 1000 (±5 %)")
    a.set_xlabel("código de 4 bits")
    a.set_ylabel("tensión sobre 75 Ω (V)")
    a.legend(loc="upper left")
    b.bar(cod[1:] - 0.5, np.diff(vpeor) / (0.7 / 15) - 1, color=G2, ec="k", lw=0.4, width=0.8)
    b.axhline(0, color="k", lw=0.5)
    b.set_xlabel("salto de código")
    b.set_ylabel("DNL (LSB)")
    guardar(fig, "dac")


@grafica
def transiciones():
    fig, (a, b) = panel()
    crudo, qm, t10, tc, _ = C.estadistica_transiciones()
    k = np.arange(0, 8)
    a.bar(k - 0.2, [crudo.count(i) for i in k], width=0.4, color="white", ec="k", lw=0.5, label="byte D")
    a.bar(k + 0.2, [qm.count(i) for i in k], width=0.4, color=G1, ec="k", lw=0.5, label="$q_m[0{:}7]$")
    a.set_xlabel("transiciones dentro de 8 bits")
    a.set_ylabel("bytes (de 256)")
    a.legend()
    k = np.arange(0, 10)
    b.bar(k, [t10.count(i) for i in k], color=G2, ec="k", lw=0.5, label="460 de datos")
    for t in tc:
        b.plot([t], [8], "kv", ms=4)
    b.text(6.2, 30, "control", fontsize=7)
    b.set_xlabel("transiciones dentro de 10 bits")
    b.set_ylabel("caracteres")
    b.legend(loc="upper left")
    guardar(fig, "transiciones")


@grafica
def disparidad():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    cr, tm = C.linea_aleatoria()
    n = np.arange(1, len(cr) + 1)
    a.plot(n, cr, color=G1, lw=0.7, label="bytes sin codificar: $\\sum (N_1 - N_0)$")
    a.plot(n, tm, "k", lw=0.8, label="TMDS: cnt")
    a.plot(n, np.sqrt(8 * n), color="k", ls=":", lw=0.6, label="$\\pm\\sqrt{8n}$")
    a.plot(n, -np.sqrt(8 * n), color="k", ls=":", lw=0.6)
    a.set_xlabel("carácter de una línea de 640 píxeles aleatorios")
    a.set_ylabel("disparidad (bits)")
    a.set_ylim(-80, 115)
    a.legend(loc="upper center", ncol=3, fontsize=7)
    guardar(fig, "disparidad")


@grafica
def cota():
    fig, (a, b) = panel()
    estados, pares = C.mapa_disparidad()
    cuenta = {}
    for c0 in estados:
        for d in range(256):
            c1 = C.TMDS.codifica(1, 0, d, c0)[1]
            cuenta[(c0, c1)] = cuenta.get((c0, c1), 0) + 1
    for (c0, c1), n in cuenta.items():
        a.plot(c0, c1, "ko", ms=1 + 6 * np.sqrt(n / 256), mfc="0.5", mew=0.4)
    a.plot([-9, 9], [-9, 9], "k:", lw=0.5)
    a.set_xlabel("cnt antes")
    a.set_ylabel("cnt después")
    a.set_xticks(range(-8, 9, 4))
    a.set_yticks(range(-8, 9, 4))
    cr, tm = C.linea_aleatoria(n=20000)
    b.hist(tm, bins=np.arange(-9, 10, 2), color=G2, ec="k", lw=0.5, density=True)
    b.set_xlabel("cnt en 20 000 bytes aleatorios")
    b.set_ylabel("fracción")
    b.set_xticks(range(-8, 9, 4))
    guardar(fig, "cota")


@grafica
def psd():
    fig, (a, b) = panel(sharey=True)
    f = np.logspace(-3, 0, 400)
    teo = np.sinc(f) ** 2
    for ax, tm, t in ((a, False, "bytes sin codificar"), (b, True, "TMDS")):
        ff, p = C.psd(C.flujo_bits(C.datos_imagen("aleatoria"), tm), nseg=4096)
        ax.plot(ff[1:], 10 * np.log10(p[1:] * np.sinc(ff[1:]) ** 2), color=G1, lw=0.6, label="medida")
        ax.plot(f, 10 * np.log10(teo), "k", lw=0.8, label="$\\mathrm{sinc}^2(fT_b)$")
        ax.set_xlabel("$f\\,T_b$")
        ax.set_title(t, fontsize=7)
        ax.set_xscale("log")
        ax.set_xlim(2e-3, 1)
        ax.set_ylim(-30, 5)
    a.set_ylabel("$S(f)/T_b$ (dB)")
    b.legend(loc="lower left")
    guardar(fig, "psd")


@grafica
def oser():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    fp = np.linspace(0, 160, 100)
    a.axhspan(625, 800, color="0.88")
    a.plot(fp, 5 * fp, "k", lw=0.8)
    for n, cn in zip(MODOS, CORTO):
        m = C.modo(n)
        a.plot(m["mhz"], 5 * m["mhz"], "ko", ms=3)
        a.text(m["mhz"] + 3, 5 * m["mhz"] - 45, cn, fontsize=7)
    a.text(5, 660, "fuera del rango del rPLL de la GW2AR-18 (CLKOUT ≤ 625 MHz)", fontsize=7)
    a.set_xlabel("$f_{pix}$ (MHz)")
    a.set_ylabel("$f_{FCLK} = 5 f_{pix}$ (MHz)")
    a.set_xlim(0, 160)
    a.set_ylim(0, 800)
    guardar(fig, "oser")


@grafica
def memoria():
    fig, (a, b) = panel()
    m = [C.modo(n) for n in MODOS]
    x = np.arange(4)
    for bpp, gris, dx in ((24, G1, -0.2), (8, "white", 0.2)):
        a.bar(x + dx, [k["ha"] * k["va"] * bpp / 1e6 for k in m], width=0.4, color=gris, ec="k", lw=0.5,
              label=f"{bpp} bits/píxel")
    a.axhline(64, color="k", ls=":", lw=0.6, label="SDRAM de 64 Mbit")
    a.axhline(0.828, color="k", ls="--", lw=0.6, label="BSRAM GW2AR-18")
    a.set_yscale("log")
    a.set_ylim(0.1, 3e4)
    a.set_xticks(x)
    a.set_xticklabels(CAT, fontsize=7)
    a.set_gid("cat")
    a.set_ylabel("memoria (Mbit)")
    a.legend(loc="upper left", fontsize=7, borderaxespad=0.2, handlelength=1.6)
    b.bar(x - 0.2, [k["ha"] * k["va"] * 24 * k["fv"] / 1e9 for k in m], width=0.4, color=G1, ec="k", lw=0.5,
          label="media")
    b.bar(x + 0.2, [24 * k["mhz"] / 1e3 for k in m], width=0.4, color="white", ec="k", lw=0.5,
          label="de pico")
    b.set_xticks(x)
    b.set_xticklabels(CAT, fontsize=7)
    b.set_gid("cat")
    b.set_ylabel("lectura a 24 bits (Gb/s)")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "memoria")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre]()
        print("ok", nombre)
