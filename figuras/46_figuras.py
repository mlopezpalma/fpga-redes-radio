"""Figuras grandes del capítulo 46: constelaciones, BER, coseno alzado, diagrama de ojo, espectro del modulador,
arquitectura y los diagramas de tiempos de las trazas del banco (evidencia/trazas/46a-mod-qpsk-arranque.json y
46b-demod-qpsk-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/41-<nombre>.png.
Uso: python figuras/46_figuras.py [nombre ...]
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

from calculos import cap46 as C  # noqa: E402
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
    fig.savefig(PNG / f"46-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- constelaciones
@figura
def constelaciones():
    fig, ax = plt.subplots(1, 3, figsize=(5.4, 2.1))
    a = ax[0]
    a.plot([-1, 1], [0, 0], "ko", ms=4)
    for x, t in ((-1, "1"), (1, "0")):
        a.text(x, 0.25, t, ha="center")
    a.set_title("BPSK: 1 bit")
    rng = np.random.default_rng(41)
    s = rng.integers(0, 4, 3006)
    i, q = C.MOD.modula(s)
    ri, rq = C.DEM.canal(i, q, 10, rng)
    zi, zq, _ = C.DEM.demod(ri, rq)
    z1 = C.DEM.Z1
    a = ax[1]
    a.plot(zi[6:] / z1, zq[6:] / z1, ".", ms=0.8, color=G2)
    for d in range(4):
        x, y = C.MOD.mapea([d])
        a.plot(x, y, "ko", ms=4)
        a.text(x[0], y[0] + 0.3, f"{d >> 1}{d & 1}", ha="center")
    a.set_title(r"QPSK: 2 bits ($E_b/N_0$ = 10 dB)")
    s = rng.integers(0, 16, 3006)
    i, q = C.QAM.modula(s)
    ri, rq = C.DEM.canal(i, q, 14 - 10 * math.log10(2.5), rng)
    zi, zq, _ = C.DEM.demod(ri, rq)
    a = ax[2]
    a.plot(zi[6:] / z1, zq[6:] / z1, ".", ms=0.6, color=G2)
    for d in range(16):
        x, y = C.QAM.mapea([d])
        a.plot(x, y, "ko", ms=3)
        a.text(x[0], y[0] + 0.45, f"{d:04b}", ha="center", fontsize=7)
    a.set_title(r"16-QAM: 4 bits (14 dB)")
    for a, lim in zip(ax, (1.6, 1.8, 4.2)):
        a.set_aspect("equal")
        a.set_xlim(-lim, lim)
        a.set_ylim(-lim, lim)
        a.axhline(0, color=G2, lw=0.4)
        a.axvline(0, color=G2, lw=0.4)
        a.set_xlabel("I")
    ax[2].set_xticks([-3, -1, 1, 3])
    ax[2].set_yticks([-3, -1, 1, 3])
    ax[0].set_ylabel("Q")
    guardar(fig, "constelaciones")


# ---------------------------------------------------------------- BER
@figura
def ber():
    eb = np.linspace(0, 20, 300)
    fig, a = plt.subplots(figsize=(5.2, 3.0))
    a.semilogy(eb, C.ber_bpsk(eb), "k-", label="BPSK y QPSK, teoría")
    a.semilogy(eb, C.ber_fsk(eb), "k:", label="FSK coherente, teoría")
    a.semilogy(eb, C.ber_qam(eb, 16), "k--", label="16-QAM, teoría")
    a.semilogy(eb, C.ber_qam(eb, 64), "k-.", label="64-QAM, teoría")
    sim = C.ber_sim()
    for mod, est, et in (("qpsk", "o", "QPSK, modelos 46a → 46b"), ("bpsk", "x", "BPSK, símbolos"),
                         ("fsk", "^", "FSK, símbolos"), ("qam16", "s", "16-QAM, modelos 46-e9 → 46-e10")):
        x = [p["ebn0"] for p in sim[mod]]
        y = [p["ber"] for p in sim[mod]]
        a.semilogy(x, y, "k" + est, ms=3.5, mfc="white", label=et)
    a.axhline(1e-5, color=G2, lw=0.5)
    a.set_ylim(1e-7, 0.5)
    a.set_xlim(0, 20)
    a.set_xlabel(r"$E_b/N_0$ (dB)")
    a.set_ylabel("BER")
    a.legend(loc="lower left", ncol=2, fontsize=7)
    guardar(fig, "ber")


# ---------------------------------------------------------------- coseno alzado
@figura
def coseno_alzado():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.2))
    t = np.linspace(-5, 5, 1001)
    f = np.linspace(0, 1.05, 500)
    for be, est in ((0, ":"), (0.25, "-."), (0.5, "--"), (1, "-")):
        a.plot(t, C.rc_tiempo(t, be), est, color="k", label=f"β = {coma(be)}")
        b.plot(f, C.rc_frec(f, be), est, color="k", label=f"β = {coma(be)}")
    a.plot(np.arange(-5, 6), np.arange(-5, 6) == 0, "ko", ms=3, mfc="white")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("t / T")
    a.set_ylabel("p(t)")
    a.set_title("ceros en t = nT para toda β")
    b.axvline(0.5, color=G2, lw=0.5)
    b.set_xlabel("f·T")
    b.set_ylabel("P(f) / T")
    b.set_title("ancho de banda (1 + β)/2T")
    b.legend(fontsize=7)
    guardar(fig, "coseno-alzado")


# ---------------------------------------------------------------- ojo
def _ojo(a, y, l, titulo, escala):
    n = 2 * l + 1
    tt = (np.arange(n) - l) / l
    ini = 40 * l
    for k in range(ini, ini + 300 * l, l):
        a.plot(tt, y[k - l:k + l + 1] / escala, color="k", lw=0.25, alpha=0.5)
    a.set_title(titulo)
    a.set_xlabel("t / T")
    a.axvline(0, color=G2, lw=0.5)


@figura
def ojo():
    l = 16
    rng = np.random.default_rng(41)
    s = rng.integers(0, 4, 2000)
    ai, _ = C.MOD.mapea(s)
    x = C.MOD.rellena(ai, l).astype(float)
    h = C.MOD.rrc_tomas((C.MOD.N - 1) * l // C.MOD.L + 1, l)
    tx = np.convolve(x, h)
    rx = np.convolve(tx, h)
    fig, ax = plt.subplots(1, 3, figsize=(5.4, 2.0), sharey=False)
    d_tx = (len(h) - 1) // 2
    _ojo(ax[0], tx[d_tx:], l, "salida del modulador", h.max())
    _ojo(ax[1], rx[2 * d_tx:], l, "tras el filtro adaptado", np.dot(h, h))
    i, q = C.MOD.modula(s)
    ri, rq = C.DEM.canal(i, q, 10, rng)
    yi, _ = C.DEM.filtra(ri, rq)
    up = np.interp(np.arange(len(yi) * l // C.MOD.L) * C.MOD.L / l, np.arange(len(yi)), yi)
    _ojo(ax[2], up[(C.MOD.N - 1) * l // C.MOD.L:], l, "modelo 46b, 10 dB", C.DEM.Z1)
    for a in ax:
        a.set_ylim(-1.8, 1.8)
    ax[0].set_ylabel("amplitud / símbolo")
    guardar(fig, "ojo")


# ---------------------------------------------------------------- espectro
@figura
def espectro():
    f, p = C.espectro_tx(nfft=1024)
    b = C.MOD.BETA
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    a.plot(f, p, "k", lw=0.7, label="modelo de 46a")
    ff = np.linspace(-2, 2, 2000)
    with np.errstate(divide="ignore"):
        a.plot(ff, 10 * np.log10(C.rc_frec(ff, b) + 1e-12), "--", color=G1, label="|G(f)|² ideal")
    h = np.asarray(C.MOD.COEF, dtype=float)
    H = np.abs(np.fft.fftshift(np.fft.fft(h, 4096))) ** 2
    fh = np.fft.fftshift(np.fft.fftfreq(4096)) * C.MOD.L
    a.plot(fh, 10 * np.log10(H / H[2048]), ":", color="k", label="|H(f)|², coeficientes")
    for x in (-(1 + b) / 2, (1 + b) / 2):
        a.axvline(x, color=G2, lw=0.5)
    a.set_ylim(-70, 5)
    a.set_xlim(-2, 2)
    a.set_xlabel("f·T (la frecuencia de muestreo es 4/T)")
    a.set_ylabel("densidad espectral (dB)")
    a.legend(loc="upper left", fontsize=7)
    guardar(fig, "espectro")


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 13)
    a.set_ylim(0, 5.4)
    a.axis("off")
    a.text(0.0, 3.6, "d\n2 bits", va="center", fontsize=7)
    caja(a, 0.8, 2.6, 1.5, 2.0, "contador\nde fase ph;\npide si\nph = 0", fs=7)
    caja(a, 2.6, 2.6, 1.4, 2.0, "mapeo\nGray\n±1, o 0\nsi ph ≠ 0", fs=7)
    registro(a, 4.1, 2.6, 2.0)
    flecha(a, 0.55, 3.6, 0.8, 3.6)
    flecha(a, 2.3, 3.6, 2.6, 3.6)
    caja(a, 4.6, 3.75, 2.1, 0.85, "FIR 26a, RRC\n25 tomas (I)", gris="0.9", fs=7)
    caja(a, 4.6, 2.6, 2.1, 0.85, "FIR 26a, RRC\n25 tomas (Q)", gris="0.9", fs=7)
    flecha(a, 4.28, 4.17, 4.6, 4.17)
    flecha(a, 4.28, 3.02, 4.6, 3.02)
    caja(a, 7.1, 2.6, 1.5, 2.0, "canal:\nDAC, radio,\nADC (o el\nbanco)", fs=7)
    flecha(a, 6.7, 4.17, 7.1, 4.17)
    flecha(a, 6.7, 3.02, 7.1, 3.02)
    caja(a, 9.0, 3.75, 2.0, 0.85, "FIR 26a, RRC\nadaptado (I)", gris="0.9", fs=7)
    caja(a, 9.0, 2.6, 2.0, 0.85, "FIR 26a, RRC\nadaptado (Q)", gris="0.9", fs=7)
    flecha(a, 8.6, 4.17, 9.0, 4.17)
    flecha(a, 8.6, 3.02, 9.0, 3.02)
    caja(a, 11.3, 2.6, 1.3, 2.0, "toma 1 de\ncada L;\nsigno → d", fs=7)
    registro(a, 12.7, 2.6, 2.0)
    flecha(a, 11.0, 4.17, 11.3, 4.17)
    flecha(a, 11.0, 3.02, 11.3, 3.02)
    a.text(2.4, 5.05, "46a: modulador", ha="center", fontsize=7.5)
    a.text(10.8, 5.05, "46b: demodulador", ha="center", fontsize=7.5)
    a.text(6.5, 1.75, "cada FIR: registro de entrada, 13 productos (simetría), cadena transpuesta de 25 sumas",
           ha="center", fontsize=7)
    a.text(6.5, 1.15, "y redondeo con saturación: 4 ciclos de latencia (capítulo «Filtros FIR»)",
           ha="center", fontsize=7)
    a.text(6.5, 0.45, "una muestra por ciclo: L = 4 muestras por símbolo; rectángulo gris = registro",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_mod():
    ondas.dibujar("46a-mod-qpsk-arranque", PNG / "46-ondas-mod.png",
                  [("clk", "reloj"), ("rst", "bit"), ("pide", "bit"), ("d", "bus"), ("iq_val", "bit"),
                   ("i", "analogica"), ("q", "analogica")], desde=0, hasta=44, ancho_in=5.4, formato="d")


@figura
def ondas_demod():
    ondas.dibujar("46b-demod-qpsk-arranque", PNG / "46-ondas-demod.png",
                  [("clk", "reloj"), ("iq_val", "bit"), ("i", "analogica"), ("yi", "analogica"),
                   ("d_val", "bit"), ("d", "bus")], desde=0, hasta=60, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
