"""Figuras grandes del capítulo 45 (Demodulación analógica).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Los datos salen de calculos/cap45.py (modelos de 45a, 45b,
43-e10 y 45-e10, Monte Carlo guardado y receptor completo) y de las trazas del banco (evidencia/trazas/).
Salida: png/40-<nombre>.png.   Uso: python figuras/45_figuras.py [nombre ...]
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
from scipy import special  # noqa: E402

from calculos import cap45 as C  # noqa: E402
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
    fig.savefig(PNG / f"45-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + 0.12, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- envolvente
@figura
def envolvente():
    th = np.linspace(0, 2 * np.pi, 2000)
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.4), sharex=True)
    for (nom, (al, be)), ls in zip(C.APROX.items(), ("-", "--", ":")):
        lo, hi = C.error_aprox(al, be)
        a.plot(np.degrees(th), 100 * (C.razon(th, al, be) - 1), color="k", ls=ls,
               label=f"{nom}: de {coma(round(100 * lo, 1))} a +{coma(round(100 * hi, 1))} %")
    a.axhline(0, color=G2, lw=0.5)
    a.set_ylabel("error de la envolvente (%)")
    a.legend(fontsize=7, loc="upper right", ncol=1)
    a.set_ylim(-5, 60)
    t, r = C.error_cordic()
    b.plot(np.degrees(t), 1e6 * (r - 1), color="k", lw=0.5)
    b.axhline(0, color=G2, lw=0.5)
    b.set_ylabel("CORDIC de 43-e10\n(partes por millón)")
    b.set_xlabel("ángulo θ de la muestra IQ (grados)")
    b.set_xticks(range(0, 361, 45))
    guardar(fig, "envolvente")


# ---------------------------------------------------------------- espectro de FM
@figura
def espectro_fm():
    fig, axs = plt.subplots(4, 1, figsize=(5.2, 4.2), sharex=True)
    for a, beta in zip(axs, (0.5, 1, 2, 5)):
        n = np.arange(-12, 13)
        amp = np.abs(special.jv(n, beta))
        a.axvspan(-(beta + 1), beta + 1, color="0.9")
        a.vlines(n, 0, amp, color="k", lw=1.6)
        a.set_ylim(0, 1.05)
        a.set_yticks([0, 0.5, 1])
        a.text(-12.5, 0.75, f"β = {coma(beta)}: {coma(round(100 * C.fraccion_carson(beta), 1))} %\nen la banda gris",
               ha="left", fontsize=7)
        a.set_ylabel(r"$|J_n(\beta)|$")
    axs[-1].set_xlabel(r"n: raya en $f_c + n f_m$ (la banda gris es la de Carson, $\pm(\beta + 1) f_m$)")
    guardar(fig, "espectro-fm")


# ---------------------------------------------------------------- ruido y umbral
@figura
def umbral():
    mc = C.montecarlo()
    g = np.array(mc["gamma_db"], float)
    gl = np.linspace(4, 45, 100)
    fig, a = plt.subplots(figsize=(5.2, 3.2))
    a.plot(gl, gl + 10 * np.log10(C.eta(1.0)), color=G1, ls="--", lw=0.7)
    a.plot(g, mc["am1"], "s", ms=3, color=G1, mfc="white", label="AM, m = 1, detector de envolvente")
    for beta, mk, ls in ((2, "^", "-."), (5, "o", "-")):
        a.plot(gl, gl + 10 * np.log10(C.ganancia_fm(beta)), color="k", ls=ls, lw=0.7)
        a.plot(g, mc[f"fm{beta}"], mk, ms=3, color="k", mfc="white", label=f"FM, β = {beta}, arcotangente")
        u = C.umbral(mc, f"fm{beta}", beta)
        a.annotate(f"umbral β = {beta}", (u, u + 10 * np.log10(C.ganancia_fm(beta))),
                   xytext=(u + 4, u + 10 * np.log10(C.ganancia_fm(beta)) - 14), fontsize=7,
                   arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.set_xlabel(r"$\gamma = P / (N_0 W)$ (dB)")
    a.set_ylabel("SNR del audio (dB)")
    a.legend(loc="upper left", fontsize=7)
    a.set_ylim(-12, 65)
    guardar(fig, "umbral")


# ---------------------------------------------------------------- discriminadores
@figura
def discriminadores():
    fr, at, pr = C.error_discriminadores()
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.3), sharex=True)
    a.plot(fr / 1e3, at - fr, "o", ms=2.5, color="k", mfc="white")
    lsb = C.FM.FS / 65536
    a.axhline(lsb / 2, color=G1, ls="--", lw=0.6)
    a.axhline(-lsb / 2, color=G1, ls="--", lw=0.6)
    a.text(-115, lsb / 2 + 0.15, "±½ LSB de frec", fontsize=7)
    a.set_ylabel("arcotangente,\nerror (Hz)")
    a.set_ylim(-3, 3)
    b.plot(fr / 1e3, (pr - fr) / 1e3, "o", ms=2.5, color="k", mfc="white", label="producto cruzado (45-e10)")
    f = np.linspace(-115e3, 115e3, 300)
    dp = 2 * np.pi * f / C.FM.FS
    b.plot(f / 1e3, (np.sin(dp) - dp) * C.FM.FS / (2 * np.pi) / 1e3, color="k", lw=0.6, label="sen Δφ − Δφ")
    b.set_ylabel("producto,\nerror (kHz)")
    b.set_xlabel("frecuencia de la portadora respecto del centro (kHz), fₛ = 240 kS/s")
    b.legend(fontsize=7)
    guardar(fig, "discriminadores")


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura_fm():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 13.2)
    a.set_ylim(0, 4.6)
    a.axis("off")
    a.text(0.0, 3.0, "I, Q", va="center", fontsize=7.5)
    caja(a, 0.8, 2.2, 2.6, 1.6, "CORDIC en modo\nvectorización\n(43-e10)\nITER + 2 ciclos", gris="0.93")
    flecha(a, 0.45, 3.0, 0.8, 3.0)
    flecha(a, 3.4, 3.3, 4.2, 3.3, "z")
    flecha(a, 3.4, 2.5, 4.2, 2.5)
    a.text(3.8, 2.62, "módulo", ha="center", fontsize=7)
    caja(a, 4.2, 3.0, 1.6, 0.7, "z − z[n−1]", fs=7)
    registro(a, 5.95, 2.2, 1.5)
    caja(a, 4.2, 2.2, 1.6, 0.6, "(retraso)", fs=7)
    flecha(a, 6.13, 3.35, 6.9, 3.35, "d")
    caja(a, 6.9, 2.75, 2.6, 1.2, "acc += α·(d·2ᶠ − acc)\nresta, producto, suma\nen un ciclo (bucle)", fs=7)
    registro(a, 9.65, 2.2, 1.75)
    a.text(8.2, 2.45, "1 DSP", ha="center", fontsize=7)
    caja(a, 10.1, 2.2, 1.6, 1.75, "redondeo\n(acc + ½)≫F", fs=7)
    flecha(a, 9.83, 3.1, 10.1, 3.1)
    for y, t in ((3.5, "audio"), (3.05, "frec"), (2.6, "módulo")):
        flecha(a, 11.7, y, 12.05, y)
        a.text(12.1, y, t, va="center", fontsize=7)
    a.text(6.2, 1.35, "d en W bits: el desbordamiento del restador es el módulo 2π de la fase", ha="center",
           fontsize=7)
    a.text(6.2, 0.8, "2ᵂ de d equivalen a fₛ; α = 1 − exp(−1/(fₛτ)) en Q0.16, τ = 50 µs", ha="center",
           fontsize=7)
    a.text(6.2, 0.25, "barras grises: registros; latencia total ITER + 5 = 21 ciclos", ha="center", fontsize=7)
    guardar(fig, "arquitectura-fm", comas=False)


@figura
def arquitectura_am():
    fig, a = plt.subplots(figsize=(5.4, 1.9))
    a.set_xlim(0, 13.8)
    a.set_ylim(0.3, 3.8)
    a.axis("off")
    a.text(0.0, 2.6, "I, Q", va="center", fontsize=7.5)
    flecha(a, 0.55, 2.6, 0.85, 2.6)
    caja(a, 0.85, 2.1, 1.45, 1.0, "|I|, |Q|\n(signo)", fs=7)
    registro(a, 2.5, 2.1, 1.0)
    caja(a, 2.9, 2.1, 2.7, 1.0, "max + min ≫ 1\ncomparador y suma", fs=7)
    registro(a, 5.8, 2.1, 1.0)
    caja(a, 6.2, 2.1, 3.3, 1.0, "bloqueador de continua\nv += Δe·2ᶠ − (v ≫ K)", fs=7)
    registro(a, 9.7, 2.1, 1.0)
    caja(a, 10.1, 2.1, 1.4, 1.0, "redondeo", fs=7)
    registro(a, 11.7, 2.1, 1.0)
    for x0, x1 in ((2.3, 2.5), (2.68, 2.9), (5.6, 5.8), (5.98, 6.2), (9.5, 9.7), (9.88, 10.1), (11.5, 11.7)):
        flecha(a, x0, 2.6, x1, 2.6)
    for y, t in ((2.85, "envolvente"), (2.35, "audio")):
        flecha(a, 11.88, y, 12.2, y)
        a.text(12.25, y, t, va="center", fontsize=7)
    a.text(6.2, 1.2, "sin multiplicadores: un comparador, sumadores y desplazamientos", ha="center", fontsize=7)
    a.text(6.2, 0.6, "polo del bloqueador p = 1 − 2⁻ᴷ; latencia 4 ciclos", ha="center", fontsize=7)
    guardar(fig, "arquitectura-am", comas=False)


# ---------------------------------------------------------------- receptor completo
@figura
def receptor():
    rx = C.receptor()
    fig, axs = plt.subplots(3, 1, figsize=(5.3, 5.2))
    a = axs[0]
    iq = rx["iq"][: 1 << 18]
    f, p = _psd(iq, C.FS_RF)
    a.plot(f / 1e3, p, color="k", lw=0.4)
    a.set_xlim(-1200, 1200)
    a.set_xlabel("frecuencia en la captura IQ (kHz), 2,4 MS/s")
    a.set_ylabel("dB")
    a.text(C.F_EMISORA / 1e3, np.max(p) - 5, "emisora", ha="center", fontsize=7)
    a.text(C.F_VECINA / 1e3, np.max(p) + 1, "vecina, +6 dB", ha="center", fontsize=7)
    a.set_ylim(np.max(p) - 75, np.max(p) + 8)
    b = axs[1]
    fr = rx["frec"]
    X = np.abs(np.fft.rfft((fr - fr.mean()) * np.hanning(len(fr)))) ** 2
    fx = np.fft.rfftfreq(len(fr), 1 / C.FM.FS)
    pk = 10 * np.log10(X / X.max() + 1e-14)
    b.plot(fx / 1e3, pk, color="k", lw=0.4)
    b.set_xlim(0, 60)
    b.set_ylim(-90, 16)
    for x, t in ((3, "M = (L + R)/2"), (19, "piloto 19 kHz"), (38, "S = (L − R)/2 en 38 kHz")):
        b.text(x, 8, t, fontsize=7, ha="left" if x == 3 else "center")
    b.set_xlabel("salida frec de 45b: la señal múltiplex (kHz)")
    b.set_ylabel("dB")
    c = axs[2]
    fa = rx["fs_audio"]
    i0 = int(0.12 * fa)
    n = np.arange(i0, i0 + int(0.02 * fa))
    c.plot(n / fa * 1e3, rx["ref"][n], color=G2, lw=2.0, label="(L + R)/2 original")
    c.plot(n / fa * 1e3, rx["mono"][n], color="k", lw=0.6, label="audio de 45b tras el filtro de 15 kHz")
    c.set_xlabel("t (ms), audio a 48 kS/s")
    c.set_ylabel("Hz de desviación")
    c.legend(fontsize=7, loc="upper center", ncol=2, bbox_to_anchor=(0.5, 1.22))
    guardar(fig, "receptor")


def _psd(x, fs, n=4096):
    seg = x[: len(x) // n * n].reshape(-1, n) * np.hanning(n)
    p = np.mean(np.abs(np.fft.fft(seg, axis=1)) ** 2, axis=0)
    return np.fft.fftshift(np.fft.fftfreq(n, 1 / fs)), np.fft.fftshift(10 * np.log10(p + 1e-20))


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_fm():
    ondas.dibujar("45b-fm-tono", PNG / "45-ondas-fm.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("i_ent", "analogica"), ("q_ent", "analogica"),
                   ("val_sal", "bit"), ("frec", "analogica"), ("audio", "analogica")],
                  desde=0, hasta=110, ancho_in=5.4)


@figura
def ondas_am():
    ondas.dibujar("45a-am-tono", PNG / "45-ondas-am.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("i_ent", "analogica"), ("q_ent", "analogica"),
                   ("val_sal", "bit"), ("env_sal", "analogica"), ("audio", "analogica")], desde=0, hasta=100,
                  ancho_in=5.4)


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
