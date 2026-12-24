"""Figuras grandes del capítulo 1: paralelismo espacial y temporal, energía, Amdahl, techo, latencia medida de
la CPU, arquitectura de 01a y su diagrama de tiempos (evidencia/trazas/01a-contador-led-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/01-<nombre>.png.
Uso: python figuras/01_figuras.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap01 as C  # noqa: E402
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
    fig.savefig(PNG / f"01-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h, w=0.18):
    a.add_patch(plt.Rectangle((x, y), w, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- espacial frente a temporal
@figura
def espacial_temporal():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.6), gridspec_kw={"width_ratios": [1, 1.25]})
    for ax in (a, b):
        ax.axis("off")
    # CPU: una ALU, las instrucciones en fila
    a.set_xlim(0, 5)
    a.set_ylim(0, 6)
    a.text(2.5, 5.7, "procesador: paralelismo temporal", ha="center", fontsize=7.5)
    caja(a, 0.2, 3.6, 1.5, 1.2, "memoria de\ninstrucciones", gris="0.9", fs=7)
    caja(a, 2.3, 3.6, 1.1, 1.2, "decodifica", fs=7)
    caja(a, 2.3, 1.8, 1.1, 1.2, "ALU\n×  +", gris="0.9", fs=7)
    caja(a, 3.9, 1.8, 1.0, 1.2, "registros", fs=7)
    flecha(a, 1.7, 4.2, 2.3, 4.2)
    flecha(a, 2.85, 3.6, 2.85, 3.0)
    flecha(a, 3.4, 2.4, 3.9, 2.4)
    a.annotate("", (3.4, 2.7), (3.9, 2.7), arrowprops={"arrowstyle": "->", "lw": 0.7})
    a.text(2.5, 1.1, "ciclo 1: x₀·h₀   ciclo 2: + x₁·h₁   …", ha="center", fontsize=7)
    a.text(2.5, 0.5, "64 MAC = 64 pasos por la misma ALU", ha="center", fontsize=7)
    # FPGA: el circuito del FIR
    b.set_xlim(0, 6.6)
    b.set_ylim(0, 6)
    b.text(3.3, 5.7, "FPGA: paralelismo espacial", ha="center", fontsize=7.5)
    xs = [0.4, 1.9, 3.4, 5.4]
    for j, x in enumerate(xs):
        et = "x[n−63]" if j == 3 else f"x[n−{j}]"
        registro(b, x - 0.05, 4.7, 0.5, w=0.7) if j < 3 else None
        b.text(x + 0.3, 5.25 if j < 3 else 4.95, et, ha="center", fontsize=7)
        caja(b, x, 3.3, 0.6, 0.6, "×", gris="0.9", fs=9)
        b.text(x + 0.3, 4.15, f"h{['₀', '₁', '₂', '₆₃'][j]}", ha="center", fontsize=7)
        flecha(b, x + 0.3, 4.7, x + 0.3, 3.9)
    b.text(4.65, 3.6, "…", fontsize=12, ha="center", va="center")
    for j in range(3):
        flecha(b, xs[j] + 0.65, 4.95, xs[j + 1] - 0.05, 4.95) if j < 2 else None
    caja(b, 1.2, 1.6, 4.2, 0.8, "árbol de sumadores\n(63 sumas a la vez)", fs=7)
    for x in xs:
        flecha(b, x + 0.3, 3.3, min(max(x + 0.3, 1.4), 5.2), 2.4)
    flecha(b, 3.3, 1.6, 3.3, 1.05)
    b.text(3.3, 0.75, "y[n]: una muestra por ciclo de reloj", ha="center", fontsize=7)
    b.text(3.3, 0.2, "64 multiplicadores = 64 DSP trabajando a la vez", ha="center", fontsize=7)
    guardar(fig, "espacial-temporal", comas=False)


# ---------------------------------------------------------------- energía
@figura
def energia():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4), gridspec_kw={"width_ratios": [1.6, 1]})
    nombres = list(C.HOROWITZ) + ["lectura caché 32 kB", "instrucción completa", "acceso a DRAM (hasta 2600)"]
    vals = list(C.HOROWITZ.values()) + [C.E_CACHE_32K, C.E_INSTRUCCION, C.E_DRAM[0]]
    y = np.arange(len(nombres))[::-1]
    a.barh(y, vals, color=[G2] * 8 + [G1, "k", "k"], height=0.6)
    a.set_xscale("log")
    a.set_yticks(y, nombres, fontsize=7)
    a.set_xlabel("pJ (45 nm, 0,9 V)")
    for yy, v in zip(y, vals):
        a.text(v * 1.3, yy, coma(v), va="center", fontsize=7)
    a.set_xlim(0.01, 3e4)
    partes = [C.E_ICACHE, C.E_REGISTROS, C.E_INSTRUCCION - C.E_ICACHE - C.E_REGISTROS - 0.1, 0.1]
    et = ["caché de\ninstrucciones", "registros", "control", "la suma"]
    izq = 0
    for v, e, g in zip(partes, et, ["0.85", "0.65", "0.45", "k"]):
        b.barh(0, v, left=izq, color=g, height=0.5, ec="k", lw=0.4)
        izq += v
    b.text(C.E_ICACHE / 2, 0.45, "caché de\ninstrucciones", ha="center", fontsize=7)
    b.annotate("registros", (C.E_ICACHE + C.E_REGISTROS / 2, -0.25), xytext=(C.E_ICACHE - 6, -0.8),
               fontsize=7, arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.text(C.E_ICACHE + C.E_REGISTROS + 19, 0.45, "control", ha="center", fontsize=7)
    b.annotate("la suma de 32 bits", (70, 0.25), xytext=(40, 1.05), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.set_ylim(-1, 1.4)
    b.set_yticks([])
    b.set_xlabel("pJ de una instrucción de suma")
    guardar(fig, "energia", comas=False)


# ---------------------------------------------------------------- Amdahl
@figura
def amdahl():
    s = np.logspace(0, 4, 300)
    fig, a = plt.subplots(figsize=(5.2, 2.6))
    for p, est in ((0.5, ":"), (0.9, "--"), (0.99, "-."), (0.999, "-")):
        a.loglog(s, C.amdahl(p, s), est, color="k", label=f"p = {coma(p)}")
        a.axhline(1 / (1 - p), color=G2, lw=0.5)
    a.loglog(s, C.amdahl(0.99, s, 0.01), color=G1, lw=1.2, label="p = 0,99 con c = 0,01")
    a.plot(s, s, color=G2, lw=0.5)
    a.text(12, 18, "S = s", color=G1, rotation=33)
    a.set_xlabel("aceleración s del trozo que va a la FPGA")
    a.set_ylabel("ganancia total S")
    a.set_ylim(1, 2000)
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "amdahl")


# ---------------------------------------------------------------- techo
@figura
def roofline():
    m = C.cpu_medida()
    I = np.logspace(-2, 3, 400)
    fig, a = plt.subplots(figsize=(5.2, 2.8))
    pk = 2 * C.K26_DSP * C.F_FPGA / 1e9
    bk = C.K26_DDR_BITS / 8 * C.K26_DDR_MTS * 1e6 / 1e9
    pt = 2 * C.TN9K_MULT * 100e6 / 1e9
    a.loglog(I, C.roofline(I, pk, bk), "k", lw=1.2, label="Kria K26: 1248 DSP a 300 MHz, DDR4")
    a.loglog(I, C.roofline(I, m["gflops_f32_matmul"], m["gbs_copia"]), "--", color="k",
             label="i7-11700KF medido (CF 32 bits)")
    a.axhline(pt, color=G1, ls=":", lw=1, label="Tang Nano 9K: 20 mult. a 100 MHz (solo π)")
    for i, nombre in ((0.5, "a·x + b"), (2 * C.TAPS / 4, "FIR 64"), (2 * 256 / 3, "matrices 256")):
        a.axvline(i, color=G2, lw=0.6)
        a.text(i * 1.08, 0.13, nombre, rotation=90, fontsize=7, color=G1)
    a.set_xlabel("intensidad aritmética I (operaciones por byte de memoria externa)")
    a.set_ylabel("rendimiento (10⁹ op/s)")
    a.set_ylim(0.1, 3000)
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "roofline")


# ---------------------------------------------------------------- latencia medida de la CPU
@figura
def latencia_cpu():
    m = C.cpu_medida()
    r = np.array(m["retraso_ns"]) / 1000
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.2, 2.2), gridspec_kw={"width_ratios": [1.5, 1]})
    bins = np.logspace(np.log10(max(r.min(), 0.5)), np.log10(r.max()) + 0.05, 60)
    a.hist(r, bins=bins, color=G1)
    a.set_xscale("log")
    a.set_yscale("log")
    a.axvline(8 / C.F_FPGA * 1e6, color="k", lw=1.2)
    a.text(8 / C.F_FPGA * 1e6 * 1.3, 3000, "FPGA: 8 ciclos\na 300 MHz,\nsiempre", fontsize=7)
    a.set_xlim(0.01, r.max() * 2)
    a.set_xlabel("retraso al despertar (µs)")
    a.set_ylabel("veces")
    rs = np.sort(r)
    b.semilogx(rs, 1 - np.arange(len(rs)) / len(rs), "k")
    b.set_yscale("log")
    b.set_xlabel("retraso (µs)")
    b.set_ylabel("fracción que lo supera")
    guardar(fig, "latencia-cpu")


# ---------------------------------------------------------------- arquitectura de 01a
@figura
def arquitectura_led():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 13.4)
    a.set_ylim(0, 5.4)
    a.axis("off")
    caja(a, 0.3, 2.6, 1.0, 0.8, "+1", fs=9)
    registro(a, 1.6, 2.4, 1.2, w=0.3)
    a.text(1.75, 3.75, "cuenta\nN bits", ha="center", fontsize=7)
    flecha(a, 1.3, 3.0, 1.6, 3.0)
    a.plot([1.9, 2.3, 2.3, 0.8, 0.8], [3.0, 3.0, 2.0, 2.0, 2.3], "k", lw=0.7)
    flecha(a, 0.8, 2.3, 0.8, 2.6)
    a.plot([2.3, 2.3], [3.0, 4.7], "k", lw=0.7)
    flecha(a, 2.3, 4.7, 10.6, 4.7)
    a.text(3.2, 4.82, "bit N−1: onda cuadrada de f_clk/2ᴺ", fontsize=7)
    flecha(a, 2.3, 3.6, 5.2, 3.6)
    a.text(2.5, 3.72, "bits N−2 … N−1−W", fontsize=7)
    caja(a, 5.2, 3.1, 1.9, 1.0, "invierte si\nbit N−1 = 1", fs=7)
    a.plot([6.15, 6.15], [4.7, 4.1], "k", lw=0.7)
    a.text(7.0, 2.75, "brillo", fontsize=7)
    flecha(a, 7.1, 3.6, 8.0, 3.1)
    flecha(a, 2.3, 2.2, 8.0, 2.2)
    a.text(2.6, 1.85, "bits W−1 … 0 (sierra del PWM)", fontsize=7)
    caja(a, 8.0, 1.9, 1.6, 1.5, "comparador\nsierra <\nbrillo", gris="0.9", fs=7)
    flecha(a, 9.6, 2.65, 10.6, 2.65)
    registro(a, 10.6, 2.25, 0.8, w=0.3)
    registro(a, 10.6, 4.3, 0.8, w=0.3)
    flecha(a, 10.9, 4.7, 11.3, 4.7)
    flecha(a, 10.9, 2.65, 11.3, 2.65)
    a.text(11.35, 4.7, "led_parpadeo", va="center", fontsize=7)
    a.text(11.35, 2.65, "led_respira", va="center", fontsize=7)
    a.text(6.7, 0.9, "gris oscuro = registro; un sumador de N bits (cadena de acarreo), un comparador de W bits,",
           ha="center", fontsize=7)
    a.text(6.7, 0.4, "W inversores y N + 2 biestables; todo cambia en el mismo flanco del reloj",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-led", comas=False)


# ---------------------------------------------------------------- diagrama de tiempos y respiración
@figura
def ondas_pwm():
    ondas.dibujar("01a-contador-led-arranque", PNG / "01-ondas-pwm.png",
                  [("clk", "reloj"), ("cuenta", "bus"), ("brillo", "bus"), ("led_respira", "bit")],
                  desde=633, hasta=689, ancho_in=5.2, formato="x")


@figura
def respiracion():
    d = json.loads((ondas.TRAZAS / "01a-contador-led-arranque.json").read_text(encoding="utf-8"))
    led = np.array([v or 0 for v in d["datos"]["led_respira"]])
    bri = np.array([v or 0 for v in d["datos"]["brillo"]])
    cnt = d["datos"]["cuenta"]
    k0 = cnt.index(0, 1) if 0 in cnt[1:] else 0      # primer ciclo tras el reset (cuenta = 0)
    k0 = next(k for k in range(1, len(cnt)) if cnt[k] == 1)   # la salida de cuenta = 0 sale un ciclo después
    led, bri = led[k0:k0 + 4096], bri[k0 - 1:k0 - 1 + 4096]
    D = led.reshape(-1, 16).mean(axis=1)
    t = np.arange(len(D)) * 16
    fig, a = plt.subplots(figsize=(5.2, 2.2))
    a.step(t, D, where="post", color="k", label="ciclo de trabajo de led_respira, medido en la traza")
    a.plot(t, bri[::16] / 16, "o", ms=1.6, color=G1, label="brillo / 2ᵂ (señal brillo de la traza)")
    a.set_xlabel("ciclo de reloj desde el reset (simulación con N = 12, W = 4)")
    a.set_ylabel("D")
    a.set_ylim(0, 1.15)
    a.legend(loc="upper right", fontsize=7)
    guardar(fig, "respiracion")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or FIG:
        FIG[nombre]()
