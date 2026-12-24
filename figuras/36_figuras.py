"""Figuras grandes del capítulo 36: el enlace, el ojo, los espectros, la bañera, BER frente a Q, las
arquitecturas de 36a y 36b y los diagramas de tiempos de las trazas del banco (evidencia/trazas/31*.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/31-<nombre>.png.
Uso: python figuras/36_figuras.py [nombre ...]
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

from calculos import cap36 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2, G3 = "0.45", "0.75", "0.88"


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
    fig.savefig(PNG / f"36-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.0):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- el enlace
@figura
def enlace():
    fig, a = plt.subplots(figsize=(5.4, 2.0))
    a.set_xlim(0, 13.9)
    a.set_ylim(0, 4.2)
    a.axis("off")
    tx = [("bytes", None), ("8b/10b\n(36a)", 1.3), ("serializador\n10:1", 1.7), ("emisor\ndiferencial", 1.6)]
    x = 0.1
    a.text(x, 3.0, "bytes\n+ K", va="center", fontsize=7)
    x = 1.0
    for t, w in tx[1:]:
        flecha(a, x - 0.35, 3.0, x, 3.0)
        caja(a, x, 2.55, w, 0.9, t, fs=7)
        x += w + 0.35
    flecha(a, x - 0.35, 3.0, x + 0.4, 3.0)
    caja(a, x + 0.4, 2.55, 2.1, 0.9, "canal: pistas,\ncable,\nconectores", gris=G3, fs=7)
    xc = x + 2.5
    a.plot([xc, xc + 0.4, xc + 0.4], [3.0, 3.0, 1.25], "k", lw=0.7)
    flecha(a, xc + 0.4, 1.3, xc + 0.4, 1.25)
    rx = [("ecualizador\n+ CDR", 1.75), ("deseriali-\nzador 1:10", 1.8), ("alineador\nde comas\n(36b)", 1.95),
          ("8b/10b\ninverso\n(36a)", 1.3)]
    x = xc + 0.4
    for t, w in rx:
        x -= w + 0.35
        caja(a, x, 0.8, w, 0.9, t, fs=7)
        flecha(a, x + w + 0.35, 1.25, x + w, 1.25)
    flecha(a, x, 1.25, x - 0.35, 1.25)
    a.text(x - 0.4, 1.25, "bytes", ha="right", va="center", fontsize=7)
    a.text(6.5, 3.85, "emisor: reloj de referencia × 10 en un PLL", ha="center", fontsize=7)
    a.text(6.5, 0.2, "receptor: el reloj de bit se recupera de las transiciones (CDR); el PRBS (36c) "
           "prueba el canal", ha="center", fontsize=7)
    guardar(fig, "enlace", comas=False)


# ---------------------------------------------------------------- ojo
@figura
def ojo():
    sobre = 40
    bits = C.bits_8b10b(300)
    rng = np.random.default_rng(31)
    fig, ax = plt.subplots(1, 3, figsize=(5.4, 1.9), sharey=True)
    for a, tt in zip(ax, (0.6, 1.0, 2.0)):
        y = C.forma_onda(bits, tt, sobre) + rng.normal(0, 0.03, len(bits) * sobre)
        # ventanas de 2 UI centradas en el instante de muestreo (final de cada bit)
        t = np.arange(2 * sobre) / sobre - 1
        for k in range(20, len(bits) - 2):
            i0 = (k + 1) * sobre - sobre
            a.plot(t, y[i0:i0 + 2 * sobre], color="k", lw=0.25, alpha=0.25)
        h = float(C.ojo_teorico(tt))
        a.axvline(0, color=G1, ls=":", lw=0.6)
        if h > 0:
            a.annotate("", (0.02, h), (0.02, -h), arrowprops=dict(arrowstyle="<->", lw=0.7))
            a.text(0.08, 0, "h", va="center")
        a.set_title(rf"$T_b/\tau$ = {coma(tt)}: h = {coma(round(h, 2))}", fontsize=7)
        a.set_xlabel("t (UI)")
        a.set_ylim(-1.15, 1.15)
    ax[0].set_ylabel("señal / A")
    guardar(fig, "ojo")


# ---------------------------------------------------------------- espectros
@figura
def espectro():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.1))
    f, p = C.psd(C.bits_azar(800_000), 1024)
    f2, p2 = C.psd(C.bits_8b10b(80_000), 1024)
    for aa in (a, b):
        aa.plot(f, 10 * np.log10(p), color=G2, lw=0.6, label="al azar")
        aa.plot(f2, 10 * np.log10(p2 + 1e-12), "k", lw=0.8, label="8b/10b")
    ff = np.linspace(0.001, 0.5, 300)
    a.plot(ff, 10 * np.log10(np.sinc(ff) ** 2), "k--", lw=0.6, label=r"sinc²$(fT_b)$")
    a.set_xlim(0, 0.5)
    a.set_ylim(-40, 5)
    a.set_xlabel(r"$f\,/\,f_b$")
    a.set_ylabel(r"$S(f)\,/\,T_b$ (dB)")
    a.legend(loc="lower left", fontsize=7)
    b.set_xscale("log")
    b.set_xlim(1e-3, 0.5)
    b.set_ylim(-40, 5)
    b.set_xlabel(r"$f\,/\,f_b$ (escala log.)")
    b.text(1.3e-3, -8, "sin continua:\nel acoplo en alterna\nno la deforma", fontsize=7)
    guardar(fig, "espectro")


# ---------------------------------------------------------------- bañera
@figura
def banera():
    ui, dj = 100.0, 20.0
    x = np.linspace(0, ui, 800)
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    for sg, est in ((1.0, ":"), (2.0, "-"), (4.0, "--")):
        a.semilogy(x, np.clip(C.banera(x, ui, dj, sg), 1e-18, 1), "k" + est, label=f"dual-Dirac, σ = {coma(sg)} ps")
    # Monte Carlo con DJ sinusoidal de 20 ps pico a pico y RJ de 2 ps: flancos de los dos lados del bit
    rng = np.random.default_rng(31)
    n = 4_000_000
    izq = dj / 2 * np.sin(rng.uniform(0, 2 * np.pi, n)) + rng.normal(0, 2.0, n)
    der = ui + dj / 2 * np.sin(rng.uniform(0, 2 * np.pi, n)) + rng.normal(0, 2.0, n)
    izq.sort()
    der.sort()
    xm = np.linspace(2, ui - 2, 60)
    ber = 0.5 * ((n - np.searchsorted(izq, xm)) + np.searchsorted(der, xm)) / n
    sel = ber > 0
    a.semilogy(xm[sel], ber[sel], "o", ms=2.5, mfc="white", color="k", label="simulado, DJ sinusoidal, σ = 2 ps")
    a.axhline(1e-12, color=G2, lw=0.5)
    a.text(4, 3e-12, "10⁻¹²", fontsize=7)
    xl = dj / 2 + 2.0 * C.Qinv(1e-12)
    a.annotate("", (xl, 1e-12), (ui - xl, 1e-12), arrowprops=dict(arrowstyle="<->", lw=0.6))
    a.text(50, 1e-16, "apertura a 10⁻¹² (σ = 2 ps)", ha="center", fontsize=7)
    a.set_ylim(1e-17, 1)
    a.set_xlabel("instante de muestreo dentro del bit (ps), UI = 100 ps (10 Gb/s), DJ = 20 ps")
    a.set_ylabel("BER")
    a.legend(loc="upper center", fontsize=7, ncol=2, bbox_to_anchor=(0.5, 1.18))
    guardar(fig, "banera")


# ---------------------------------------------------------------- BER frente a Q
@figura
def ber_q():
    q = np.linspace(0.5, 8, 300)
    fig, a = plt.subplots(figsize=(5.4, 2.2))
    a.semilogy(q, C.Q(q), "k", label="Q(Q)")
    a.semilogy(q, C.Q_aprox(q), "--", color=G1, label="aproximación asintótica")
    qs = np.arange(1, 4.51, 0.5)
    mc = [C.ber_montecarlo(x, n=20_000_000, semilla=int(10 * x)) for x in qs]
    a.semilogy(qs, mc, "o", ms=3, mfc="white", color="k", label="simulado (2·10⁷ bits)")
    for p in (1e-9, 1e-12, 1e-15):
        x = C.Qinv(p)
        a.plot([x, x], [1e-17, p], ":", color=G1, lw=0.6)
        a.text(x + 0.08, p * 3, f"{coma(round(x, 2))}", fontsize=7)
    a.set_ylim(1e-16, 1)
    a.set_xlabel("factor Q = (μ₁ − μ₀)/(σ₁ + σ₀)")
    a.set_ylabel("BER")
    a.legend(loc="lower left")
    guardar(fig, "ber-q")


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_8b10b():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 6.6)
    a.axis("off")
    a.text(0.0, 5.6, "EDCBA\n(x)", va="center", fontsize=7)
    a.text(0.0, 4.0, "HGF\n(y)", va="center", fontsize=7)
    caja(a, 1.1, 5.1, 2.0, 1.0, "tabla 5b/6b\n(32 + K.28)", fs=7)
    caja(a, 3.6, 5.1, 2.2, 1.0, "complementa si\nRD+ y desequil.", fs=7)
    caja(a, 1.1, 3.5, 2.0, 1.0, "tabla 3b/4b\n(P7, A7, K)", fs=7)
    caja(a, 3.6, 3.5, 2.2, 1.0, "complementa si\nRD6+ y desequil.", fs=7)
    flecha(a, 0.7, 5.6, 1.1, 5.6)
    flecha(a, 0.7, 4.0, 1.1, 4.0)
    flecha(a, 3.1, 5.6, 3.6, 5.6)
    flecha(a, 3.1, 4.0, 3.6, 4.0)
    flecha(a, 4.7, 5.1, 4.7, 4.5)
    a.text(4.8, 4.75, "RD6", fontsize=7)
    registro(a, 7.0, 3.5, 2.6)
    flecha(a, 5.8, 5.6, 7.0, 5.6, "abcdei")
    flecha(a, 5.8, 4.0, 7.0, 4.0, "fghj")
    flecha(a, 7.18, 4.8, 8.0, 4.8)
    a.text(8.1, 4.8, "cod[9:0]", va="center", fontsize=7)
    caja(a, 8.0, 2.6, 2.4, 0.7, "RD (1 biestable)", gris="0.85", fs=7)
    a.plot([5.8, 6.4, 6.4, 8.0], [3.7, 3.7, 2.95, 2.95], "k", lw=0.6)
    a.plot([10.4, 10.9, 10.9, 4.7], [2.95, 2.95, 6.35, 6.35], "k", lw=0.6)
    flecha(a, 4.7, 6.35, 4.7, 6.12)
    a.text(8.5, 6.45, "RD hacia la tabla 5b/6b del carácter siguiente", ha="center", fontsize=7)
    a.text(0.0, 2.95, "codificador: un ciclo", va="center", fontsize=7)
    # decodificador
    a.text(0.0, 1.0, "dec_ent[9:0]", va="center", fontsize=7)
    caja(a, 2.0, 0.4, 2.6, 1.2, "ROM 1024 × 11\n(BRAM, de modelo.py)", gris=G3, fs=7)
    flecha(a, 1.45, 1.0, 2.0, 1.0)
    registro(a, 4.75, 0.4, 1.2)
    flecha(a, 4.93, 1.0, 5.6, 1.0)
    caja(a, 5.6, 0.4, 2.9, 1.2, "byte, k;\nválido en RD−, en RD+\n→ err_cod, err_disp", fs=7)
    caja(a, 8.9, 0.4, 2.8, 1.2, "RD: signo de la\ndisparidad del símbolo", gris="0.85", fs=7)
    a.text(0.0, 1.95, "decodificador: un ciclo", va="center", fontsize=7)
    guardar(fig, "arquitectura-8b10b", comas=False)


@figura
def arquitectura_alineador():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 5.2)
    a.axis("off")
    # ventana de 20 bits
    for i in range(20):
        a.add_patch(plt.Rectangle((1.0 + 0.45 * i, 3.9), 0.45, 0.5, fc=G3 if i < 10 else "white", ec="k", lw=0.5))
    a.text(1.0 + 0.45 * 5, 4.6, "prev (palabra anterior)", ha="center", fontsize=7)
    a.text(1.0 + 0.45 * 15, 4.6, "ent (palabra actual)", ha="center", fontsize=7)
    a.text(0.0, 4.15, "w[19:0]", va="center", fontsize=7)
    for o, y in ((0, 3.35), (3, 2.85), (9, 2.35)):
        x0 = 1.0 + 0.45 * o
        a.plot([x0, x0 + 0.45 * 7], [y, y], "k", lw=1.6)
        a.plot([x0 + 0.45 * 7, x0 + 0.45 * 10], [y, y], color=G1, lw=0.8)
        a.text(x0 - 0.1, y, f"o = {o}", ha="right", va="center", fontsize=7)
    a.text(5.9, 1.85, "⋮  diez comparadores de 7 bits (0011111 o 1100000)", ha="center", fontsize=7)
    caja(a, 10.3, 2.4, 1.9, 1.4, "codificador\nde prioridad\n→ desfase", fs=7)
    flecha(a, 9.6, 3.1, 10.3, 3.1)
    caja(a, 3.0, 0.3, 4.4, 1.0, "barril: w[19 − desfase −: 10]", fs=7)
    a.plot([11.25, 11.25, 7.4], [2.4, 0.8, 0.8], "k", lw=0.6)
    registro(a, 7.8, 0.3, 1.0)
    flecha(a, 7.4, 0.8, 7.8, 0.8)
    flecha(a, 7.98, 0.8, 8.7, 0.8)
    a.text(8.8, 0.8, "sal[9:0], coma,\nbloqueado", va="center", fontsize=7)
    guardar(fig, "arquitectura-alineador", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_8b10b():
    ondas.dibujar("36a-8b10b", PNG / "36-ondas-8b10b.png",
                  [("clk", "reloj"), ("rst", "bit"), ("ent_val", "bit"), ("ent_k", "bit"), ("ent_dato", "bus"),
                   ("cod_val", "bit"), ("cod", "bus"), ("cod_rd", "bit"), ("dec_val", "bit"),
                   ("dec_dato", "bus"), ("dec_k", "bit")], desde=0, hasta=18, ancho_in=5.2)


@figura
def ondas_alineador():
    ondas.dibujar("36b-alineador", PNG / "36-ondas-alineador.png",
                  [("clk", "reloj"), ("rst", "bit"), ("ent_val", "bit"), ("ent", "bus"), ("coma", "bit"),
                   ("bloqueado", "bit"), ("desfase", "bus"), ("sal", "bus")], desde=0, hasta=22, ancho_in=5.2)


@figura
def ondas_prbs():
    ondas.dibujar("36c-prbs", PNG / "36-ondas-prbs.png",
                  [("clk", "reloj"), ("rst", "bit"), ("gen_en", "bit"), ("inyecta", "bit"), ("gen", "bus"),
                   ("chk_val", "bit"), ("chk", "bus"), ("err_pal", "bus"), ("errores", "bus")],
                  desde=0, hasta=24, ancho_in=5.2)


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
