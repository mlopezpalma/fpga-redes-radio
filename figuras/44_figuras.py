"""Figuras grandes del capítulo 44: arquitectura del DDC, plan de frecuencias de la FM, espectros del modelo bit a
bit, presupuesto de bits, el ADC sigma-delta con comparador LVDS y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/44a-ddc-arranque.json y 44b-sd-lvds-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/39-<nombre>.png.
Uso: python figuras/44_figuras.py [nombre ...]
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

from calculos import cap44 as C  # noqa: E402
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
    fig.savefig(PNG / f"44-{nombre}.png", dpi=300)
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
def arquitectura_ddc():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 13)
    a.set_ylim(0, 5.4)
    a.axis("off")
    a.text(0.0, 3.0, "x (ADC)\n12 bits", va="center", fontsize=7)
    caja(a, 1.2, 2.6, 1.3, 0.8, "retardo\n3 ciclos", fs=7)
    flecha(a, 0.9, 3.0, 1.2, 3.0)
    caja(a, 3.3, 2.6, 1.3, 0.8, "NCO 43a\n(FCW)", gris="0.9", fs=7)
    for y, t, lt in ((4.0, "× cos", "I"), (1.9, "× (−sen)", "Q")):
        caja(a, 3.3, y - 0.4, 1.3, 0.8, t, fs=7)
        registro(a, 4.7, y - 0.4, 0.8)
        caja(a, 5.05, y - 0.4, 1.3, 0.8, "redondeo\n÷2⁹ → 18", fs=7)
        registro(a, 6.45, y - 0.4, 0.8)
        caja(a, 6.85, y - 0.4, 1.7, 0.8, "CIC 29a\n↓16, N = 4", gris="0.9", fs=7)
        caja(a, 8.95, y - 0.4, 1.9, 0.8, "FIR 26a\n21 tomas", gris="0.9", fs=7)
        caja(a, 11.2, y - 0.4, 0.9, 0.8, "↓2", fs=7)
        flecha(a, 4.6, y, 4.7, y)
        flecha(a, 6.35, y, 6.45, y)
        flecha(a, 6.63, y, 6.85, y)
        flecha(a, 8.55, y, 8.95, y)
        flecha(a, 10.85, y, 11.2, y)
        flecha(a, 12.1, y, 12.5, y)
        a.text(12.55, y, lt, va="center", fontsize=7.5)
    a.plot([2.5, 2.95, 2.95], [3.0, 3.0, 4.0], "k", lw=0.7)
    a.plot([2.95, 2.95], [3.0, 1.9], "k", lw=0.7)
    flecha(a, 2.95, 4.0, 3.3, 4.0)
    flecha(a, 2.95, 1.9, 3.3, 1.9)
    flecha(a, 3.95, 3.4, 3.95, 3.6)
    flecha(a, 3.95, 2.6, 3.95, 2.3)
    a.text(6.5, 0.75, "seno y coseno del NCO: 16 bits, 3 ciclos después de la fase", ha="center", fontsize=7)
    a.text(6.5, 5.1, "fs", ha="center", fontsize=7)
    a.text(9.9, 5.1, "fs/16", ha="center", fontsize=7)
    a.text(11.65, 5.1, "fs/32", ha="center", fontsize=7)
    a.text(6.5, 0.15, "gris claro: diseños de otros capítulos instanciados por su ruta; rectángulo gris = registro",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-ddc", comas=False)


# ---------------------------------------------------------------- plan de frecuencias
@figura
def plan_fm():
    fig, axs = plt.subplots(3, 1, figsize=(5.2, 3.2), sharex=True)
    f = np.linspace(C.FM[0], C.FM[1], 400)
    for a, fs in zip(axs, (56e6, 65e6, 80e6)):
        for k, (col, y) in enumerate((("k", 3), ("0.4", 2), ("0.65", 1)), start=1):
            ap = np.array([C.plegada(k * v, fs) for v in f]) / 1e6
            a.scatter(ap, np.full_like(ap, y), s=0.8, color=col)
            ae = C.plegada(k * C.F_EMISORA, fs) / 1e6
            a.plot([ae], [y], "v", color="k", ms=3.5)
        a.set_yticks([1, 2, 3])
        a.set_yticklabels(["3.er arm.", "2.º arm.", "banda"])
        a.set_ylim(0.4, 3.6)
        a.set_xlim(0, 40)
        z = C.zona(C.F_EMISORA, fs)
        a.text(40.5, 2, f"fs = {coma(fs / 1e6)} MS/s\nzona {z}", fontsize=7, va="center")
    axs[-1].set_xlabel("frecuencia aparente |f_d| (MHz); triángulo: la emisora de 100 MHz y sus armónicos")
    guardar(fig, "plan-fm")


# ---------------------------------------------------------------- espectros por el modelo
@figura
def espectro_ddc():
    fs = C.FS
    n_sal = 1024
    d = C.DDC.D
    xs, yi, yq = C.prueba_espectro(n_sal)
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.3))
    m = n_sal * d
    x = np.array(xs[-m:], float)
    p = np.abs(np.fft.rfft(x * C.hann(m))) ** 2
    p = 10 * np.log10(p / p.max() + 1e-20)
    fa = np.arange(len(p)) / m * fs / 1e6
    a.plot(fa, p, "k", lw=0.4)
    a.set_xlim(0, fs / 2e6)
    a.set_ylim(-130, 5)
    a.set_xlabel("frecuencia aparente a la entrada (MHz)")
    a.set_ylabel("dB")
    a.text(1, -20, "la emisora y su vecina, plegadas desde la zona 4", fontsize=7)
    z = np.array(yi[-n_sal:]) + 1j * np.array(yq[-n_sal:])
    q = np.abs(np.fft.fftshift(np.fft.fft(z * C.hann(n_sal)))) ** 2
    q = 10 * np.log10(q / q.max() + 1e-20)
    fo = (np.arange(n_sal) - n_sal / 2) / n_sal * fs / d / 1e3
    b.plot(fo, q, "k", lw=0.5)
    b.axvspan(-0.15 * fs / 16e3, 0.15 * fs / 16e3, color="0.9", lw=0, zorder=0)
    b.set_xlim(fo[0], fo[-1])
    b.set_ylim(-130, 5)
    b.set_xlabel("frecuencia a la salida del DDC (kHz); gris: banda útil")
    b.set_ylabel("dB")
    guardar(fig, "espectro-ddc")


@figura
def bits_ruido():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    sigmas = [0.05, 0.25, 0.5, 1, 2, 4, 8]
    for wm, mk in ((13, "v"), (14, "s"), (16, "^"), (18, "o")):
        vals = [C.experimento_ganancia(sigma=s, wm=wm) for s in sigmas]
        a.semilogx(sigmas, [v[1] for v in vals], "k" + mk + "-", ms=3.5, lw=0.6, mfc="white",
                   label=f"W = {wm}")
    si = [C.experimento_ganancia(sigma=s)[0] for s in sigmas]
    a.semilogx(sigmas, si, color=G1, ls="--", label="SNR a la entrada")
    a.semilogx(sigmas, [v + C.ganancia_cadena_db() for v in si], color=G1, ls=":", label="entrada + ganancia")
    a.set_xlabel("ruido analógico a la entrada del ADC (LSB eficaces)")
    a.set_ylabel("SNR (dB)")
    a.legend(ncol=2, loc="lower left")
    a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "bits-ruido")


# ---------------------------------------------------------------- sigma-delta con LVDS
@figura
def lvds_esquema():
    fig, a = plt.subplots(figsize=(5.2, 2.3))
    a.set_xlim(0, 12)
    a.set_ylim(0, 5)
    a.axis("off")
    a.text(0.0, 3.6, "v_in", fontsize=7.5, va="center")
    a.plot([0.6, 2.2], [3.6, 3.6], "k", lw=0.7)
    a.fill([2.2, 2.2, 3.4], [2.4, 4.0, 3.2], fc="white", ec="k", lw=0.7)
    a.text(2.3, 3.6, "+", fontsize=8, va="center")
    a.text(2.3, 2.8, "−", fontsize=8, va="center")
    a.text(2.25, 4.25, "receptor LVDS\n(comparador)", fontsize=7)
    flecha(a, 3.4, 3.2, 4.1, 3.2)
    a.add_patch(plt.Rectangle((4.1, 2.7), 1.0, 1.0, fc="0.85", ec="k", lw=0.7))
    a.text(4.6, 3.2, "D   Q", ha="center", va="center", fontsize=7)
    a.text(4.6, 2.45, "clk", ha="center", fontsize=7)
    a.plot([5.1, 6.0], [3.2, 3.2], "k", lw=0.7)
    a.text(5.3, 3.35, "fb", fontsize=7)
    a.plot([6.0, 6.0, 1.6, 1.6], [3.2, 0.9, 0.9, 2.8], "k", lw=0.7)
    a.plot([1.6, 2.2], [2.8, 2.8], "k", lw=0.7)
    a.add_patch(plt.Rectangle((3.4, 0.75), 1.2, 0.3, fc="white", ec="k", lw=0.7))
    a.text(4.0, 1.2, "R", ha="center", fontsize=7)
    a.plot([2.4, 2.4], [0.9, 0.55], "k", lw=0.7)
    a.plot([2.1, 2.7], [0.55, 0.55], "k", lw=1.0)
    a.plot([2.1, 2.7], [0.42, 0.42], "k", lw=1.0)
    a.plot([2.4, 2.4], [0.42, 0.15], "k", lw=0.7)
    a.text(2.8, 0.4, "C", fontsize=7)
    a.text(1.0, 1.55, "v_RC", fontsize=7)
    a.text(4.3, 0.15, "patilla de salida (VCCIO) → RC", fontsize=7)
    flecha(a, 6.0, 3.2, 6.6, 3.2)
    caja(a, 6.6, 2.7, 1.8, 1.0, "sincronizador\n±1", fs=7)
    flecha(a, 8.4, 3.2, 8.8, 3.2)
    caja(a, 8.8, 2.7, 1.6, 1.0, "CIC 29a\n↓256, N = 3", gris="0.9", fs=7)
    flecha(a, 10.4, 3.2, 11.0, 3.2)
    a.text(11.05, 3.2, "y\n16 bits", fontsize=7, va="center")
    a.text(6.8, 1.7, "dentro de la FPGA: dos biestables y el CIC", fontsize=7)
    guardar(fig, "lvds-esquema", comas=False)


@figura
def lvds_espectro():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    n = 1 << 17
    t = np.arange(n)
    k0 = 41
    vin = C.SD.VO / 2 + 0.25 * np.sin(2 * np.pi * k0 * t / n)
    for trc, col in ((0.01, "k"), (0.1, G1)):
        bits, _ = C.bucle_np(vin, n, trc, C.SD.VO, C.SD.VO / 2, C.SIGMA_C)
        x = 2.0 * bits - 1
        p = np.abs(np.fft.rfft((x - x.mean()) * C.hann(n))) ** 2 * 2 / (0.375 * n)
        f = np.arange(len(p)) / n
        # media por octavas fraccionarias para que se lea el suelo
        fb = np.logspace(np.log10(2 / n), np.log10(0.5), 160)
        idx = np.searchsorted(f, fb)
        med = [p[i:j].mean() if j > i else np.nan for i, j in zip(idx[:-1], idx[1:])]
        a.loglog(fb[:-1], med, color=col, lw=0.8, label=f"bucle, T/RC = {coma(trc)}")
        a.loglog(f[1:], (1 / 3) * 2 * C.ntf2(f[1:], math.exp(-trc)), color=col, ls=":", lw=0.8)
    a.set_xlabel("f / fs")
    a.set_ylabel("densidad del error (1/(ciclo/muestra))")
    a.set_ylim(1e-9, 10)
    a.legend(loc="lower right")
    a.text(3e-5, 2, "punteado: σ²·2·|NTF|² de la ecuación; el pico es el tono de prueba", fontsize=7)
    guardar(fig, "lvds-espectro")


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_ddc():
    ondas.dibujar("44a-ddc-arranque", PNG / "44-ondas-ddc.png",
                  [("clk", "reloj"), ("rst", "bit"), ("x", "analogica"), ("mi", "analogica"), ("c_val", "bit"),
                   ("ci", "analogica"), ("f_val", "bit"), ("y_val", "bit"), ("y_i", "analogica")],
                  desde=0, hasta=120, ancho_in=5.4)


@figura
def ondas_lvds():
    ondas.dibujar("44b-sd-lvds-arranque", PNG / "44-ondas-lvds.png",
                  [("clk", "reloj"), ("comp", "bit"), ("fb", "bit"), ("b2", "bit")],
                  desde=0, hasta=40, ancho_in=5.2)


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
