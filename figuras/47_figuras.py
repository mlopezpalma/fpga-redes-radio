"""Figuras grandes del capítulo 47: cadena del receptor, arquitecturas, adquisición y jitter del lazo de Costas,
constelación, curvas S de Gardner, AGC y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/47a-costas-arranque.json y 47b-gardner-arranque.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/42-<nombre>.png.
Uso: python figuras/47_figuras.py [nombre ...]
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

from calculos import cap47 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
PI = math.pi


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
    fig.savefig(PNG / f"47-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08", fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- diagramas de bloques
@figura
def cadena():
    fig, a = plt.subplots(figsize=(5.4, 1.6))
    a.set_xlim(0, 12.4)
    a.set_ylim(0.2, 3.2)
    a.axis("off")
    bloques = [(0.0, "DDC y filtro\nadaptado", "0.9"), (2.25, "AGC\n(47c)", "white"),
               (4.5, "reloj:\nGardner (47b)", "white"), (6.95, "portadora:\nCostas (47a)", "white"),
               (9.4, "decisor y\ndiferencial", "0.9")]
    for x, t, g in bloques:
        caja(a, x, 1.6, 1.85, 1.0, t, gris=g, fs=7)
    for x0, x1, t in ((1.85, 2.25, ""), (4.1, 4.5, ""), (6.35, 6.95, "1 muestra\n/símbolo"), (8.8, 9.4, "")):
        flecha(a, x0, 2.1, x1, 2.1)
        if t:
            a.text((x0 + x1) / 2, 2.75, t, ha="center", fontsize=7)
    a.text(1.0, 2.85, "2 muestras/símbolo", ha="center", fontsize=7)
    flecha(a, 11.25, 2.1, 11.9, 2.1)
    a.text(12.0, 2.1, "bits", va="center", fontsize=7)
    for x, t in ((3.17, "amplitud:\nfija $K_d$"), (5.42, "instante de\nmuestreo y ppm"), (7.87, "fase y\nfrecuencia"),
                 (10.32, "ambigüedad\nde kπ/2")):
        a.text(x, 1.05, t, ha="center", va="top", fontsize=7)
    a.text(0.92, 1.05, "capítulos de\nreceptores y\nmodulaciones", ha="center", va="top", fontsize=7)
    guardar(fig, "cadena", comas=False)


@figura
def arquitectura_costas():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 5.2)
    a.axis("off")
    a.text(0.0, 3.6, "ent_i,\nent_q", va="center", fontsize=7)
    flecha(a, 1.0, 3.6, 1.6, 3.6)
    caja(a, 1.6, 3.0, 1.6, 1.2, "4 productos\n(4 DSP)", fs=7)
    registro(a, 3.3, 3.0, 1.2)
    caja(a, 3.75, 3.0, 1.5, 1.2, "sumas\n÷ 2ᴬ⁻¹", fs=7)
    registro(a, 5.35, 3.0, 1.2)
    flecha(a, 3.48, 3.6, 3.75, 3.6)
    flecha(a, 5.53, 3.6, 5.85, 3.6)
    caja(a, 5.85, 3.0, 1.9, 1.2, "detector\nsigno(I)·Q\n[− signo(Q)·I]", fs=7)
    registro(a, 7.85, 3.0, 1.2)
    flecha(a, 8.03, 3.6, 8.35, 3.6)
    caja(a, 8.35, 3.0, 2.0, 1.2, "PI: e·2ᴳᴾ +\nΣ e·2ᴳᴵ + fcw0", fs=7)
    registro(a, 10.45, 3.0, 1.2)
    a.text(5.45, 4.45, "sal_i, sal_q", ha="center", fontsize=7)
    a.text(7.95, 4.45, "err", ha="center", fontsize=7)
    a.text(10.55, 4.45, "fcw (frec = Σ)", ha="center", fontsize=7)
    caja(a, 3.2, 0.6, 6.6, 1.4, "NCO de 43a: acumulador de 32 bits\ny tabla de un cuarto de onda; 4 ciclos\n"
         "de la palabra de sintonía al seno y al coseno", gris="0.9", fs=7)
    a.plot([10.63, 11.0, 11.0, 9.95], [3.6, 3.6, 1.3, 1.3], "k", lw=0.7)
    flecha(a, 9.95, 1.3, 9.8, 1.3)
    a.plot([3.2, 2.4], [1.3, 1.3], "k", lw=0.7)
    flecha(a, 2.4, 1.3, 2.4, 3.0)
    a.text(2.5, 2.3, "cos θ̂, sen θ̂", fontsize=7)
    a.text(6.2, 0.15, f"rectángulo gris = registro; el lazo da la vuelta en {C.COSTAS.RETARDO} ciclos", ha="center",
           fontsize=7)
    guardar(fig, "arquitectura-costas", comas=False)


@figura
def arquitectura_gardner():
    fig, a = plt.subplots(figsize=(5.4, 2.7))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 5.4)
    a.axis("off")
    a.text(0.0, 3.9, "ent", va="center", fontsize=7)
    flecha(a, 0.45, 3.9, 0.7, 3.9)
    caja(a, 0.7, 3.3, 1.7, 1.2, "ventana\nx[m−1..m+2]\n4 registros", fs=7)
    flecha(a, 2.4, 3.9, 2.7, 3.9)
    caja(a, 2.7, 3.3, 1.6, 1.2, "v₂, v₁, v₀\n(sumas)", fs=7)
    registro(a, 4.4, 3.3, 1.2)
    flecha(a, 4.58, 3.9, 4.85, 3.9)
    caja(a, 4.85, 3.3, 1.5, 1.2, "v₂·μ + v₁\n(DSP)", fs=7)
    registro(a, 6.45, 3.3, 1.2)
    flecha(a, 6.63, 3.9, 6.9, 3.9)
    caja(a, 6.9, 3.3, 1.6, 1.2, "(·)·μ/2 + v₀\n(DSP)", fs=7)
    registro(a, 8.6, 3.3, 1.2)
    a.text(8.7, 4.7, "y", ha="center", fontsize=7)
    flecha(a, 8.78, 3.9, 9.1, 3.9)
    caja(a, 9.1, 3.3, 1.9, 1.2, "Gardner (DSP)\ny(k−½)·\n(y(k) − y(k−1))", fs=7)
    registro(a, 11.1, 3.3, 1.2)
    a.text(11.2, 4.7, "err", ha="center", fontsize=7)
    caja(a, 9.1, 0.9, 1.9, 1.3, "PI una vez\npor símbolo:\nw = ½ + …", fs=7)
    a.plot([11.28, 11.6, 11.6, 11.0], [3.9, 3.9, 1.55, 1.55], "k", lw=0.7)
    flecha(a, 11.1, 1.55, 11.0, 1.55)
    caja(a, 5.2, 0.9, 3.0, 1.3, "contador η − w (mód 1):\ndesborda → aviso;\nμ = η/w ≈ 2η", gris="0.9", fs=7)
    flecha(a, 9.1, 1.55, 8.2, 1.55, "w", dy=0.1)
    a.plot([5.2, 4.3, 4.3], [1.55, 1.55, 2.6], "k", lw=0.7)
    a.text(3.1, 2.7, "μ (cada etapa lleva su copia)", fontsize=7)
    flecha(a, 4.3, 2.6, 4.3, 3.3)
    a.text(6.0, 0.25, "el aviso se retrasa 4 ciclos para llegar con su interpolante; sal_val marca los símbolos",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-gardner", comas=False)


# ---------------------------------------------------------------- resultados del modelo
@figura
def adquisicion():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    for df, est in ((0.002, "-"), (0.006, "--"), (0.010, ":")):
        fr, _, ph = C.adquisicion(df, n=1500, ruido=0)
        a.plot(fr, "k", ls=est, label=f"Δf = {coma(df)}")
        u = np.unwrap(ph * 2) / 2
        b.plot(u / PI, "k", ls=est)
    a.set_xlabel("n (muestras)")
    a.set_ylabel("frec / 2³² (ciclos por muestra)")
    a.legend(loc="lower right")
    b.set_xlabel("n (muestras)")
    b.set_ylabel("error de fase / π (sin envolver)")
    b.axhline(0, color=G2, lw=0.5)
    guardar(fig, "adquisicion")


@figura
def jitter_esn0():
    fig, a = plt.subplots(figsize=(5.0, 2.5))
    es = np.array([6, 10, 14, 18, 22])
    x = np.linspace(4, 24, 50)
    for (gp, gi), m in (((13, 6), "o"), ((14, 8), "s"), ((15, 10), "^")):
        aa, bb = C.ab_47a(gp, gi)
        blt = 0.5 * np.sum(C.h_47a(aa, bb) ** 2)
        med = [C.jitter(gp, gi, int(e)) for e in es]
        a.semilogy(x, blt / 10 ** (x / 10), "k", lw=0.7)
        a.semilogy(es, med, m, ms=4, color="k", mfc="white", label=f"GP = {gp}, GI = {gi}: $B_LT$ = {coma(round(blt, 4))}")
    a.set_xlabel(r"$E_s/N_0$ (dB)")
    a.set_ylabel("varianza de θ̂ (rad²)")
    a.legend(loc="lower left", fontsize=7)
    guardar(fig, "jitter-esn0")


@figura
def constelacion():
    n = 2500
    xi, xq, _ = C.COSTAS.senal(n, 0.003, 0.5, ruido=40, qpsk=1, semilla=8)
    si, sq, _, _ = C.COSTAS.ejecuta(xi, xq, qpsk=1)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.0, 2.5))
    a.plot(xi[1000:], xq[1000:], ".", ms=1, color="k")
    b.plot(si[1000:], sq[1000:], ".", ms=1, color="k")
    a.set_title("entrada: gira 0,003 vueltas por muestra", fontsize=7)
    b.set_title("salida de 47a, enganchado", fontsize=7)
    for ax in (a, b):
        ax.set_aspect("equal")
        ax.set_xlim(-1500, 1500)
        ax.set_ylim(-1500, 1500)
        ax.set_xticks([-1000, 0, 1000])
        ax.set_yticks([-1000, 0, 1000])
        ax.set_xlabel("I (LSB)")
    a.set_ylabel("Q (LSB)")
    guardar(fig, "constelacion")


@figura
def curva_s_alfa():
    fig, a = plt.subplots(figsize=(5.0, 2.5))
    t = np.linspace(-0.5, 0.5, 300)
    for al, est, m in ((0.25, ":", "^"), (0.5, "-", "o"), (1.0, "--", "s")):
        a.plot(t, C.s_gardner(t, al), "k", ls=est, label=f"α = {coma(al)}")
        tm, sm = C.s_gardner_medida(al, puntos=11)
        a.plot(tm, sm, m, ms=3.5, color="k", mfc="white")
    a.axhline(0, color=G2, lw=0.5)
    a.set_xlabel("error de temporización τ / T")
    a.set_ylabel("S(τ) = E[e] / A²")
    a.legend(loc="upper left")
    guardar(fig, "curva-s-alfa")


@figura
def agc_saltos():
    fig, axs = plt.subplots(2, 2, figsize=(5.4, 3.0), sharex=True)
    niveles = [100, 1000, 30]
    for col, log in ((0, False), (1, True)):
        x, y, g = C.agc_respuesta(niveles, n=6000, log=log)
        axs[0, col].plot(y, color="k", lw=0.3)
        axs[0, col].set_ylim(-2100, 2100)
        axs[1, col].semilogy(g / 2 ** C.AGC.GF, "k")
        axs[1, col].set_xlabel("n (muestras)")
        axs[0, col].set_title("lineal (47c)" if not log else "multiplicativo (ejercicio 9)", fontsize=7)
    axs[0, 0].set_ylabel("y (LSB)")
    axs[1, 0].set_ylabel("ganancia g")
    guardar(fig, "agc-saltos")


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_costas():
    ondas.dibujar("47a-costas-arranque", PNG / "47-ondas-costas.png",
                  [("ent_i", "analogica"), ("sal_i", "analogica"), ("sal_q", "analogica"), ("err", "analogica"),
                   ("frec", "analogica")], desde=0, hasta=400, ancho_in=5.2)


@figura
def ondas_gardner():
    ondas.dibujar("47b-gardner-arranque", PNG / "47-ondas-gardner.png",
                  [("clk", "reloj"), ("ent", "analogica"), ("y", "analogica"), ("sal_val", "bit"), ("sal", "bus"),
                   ("paso", "analogica")], desde=700, hasta=732, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
