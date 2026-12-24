"""Figuras grandes del capítulo 37: BER simulada con el modelo frente a la teoría, el mapa de Shannon, la
profundidad de rastreo, los supervivientes del Viterbi, Reed-Solomon, las arquitecturas de 37a y 37b y el
diagrama de tiempos de la traza del banco (evidencia/trazas/37b-viterbi-rastreo.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/32-<nombre>.png.
Uso: python figuras/37_figuras.py [nombre ...]
"""
import math
import random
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

from calculos import cap37 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2, G3 = "0.45", "0.75", "0.9"
VIT = C.VIT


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
    fig.savefig(PNG / f"37-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- BER
@figura
def ber():
    fig, a = plt.subplots(figsize=(5.4, 3.9))
    e = np.linspace(0, 11, 300)
    a.semilogy(e, C.ber_bpsk(e), "k-", lw=1.0, label="BPSK sin código (teoría)")
    xh, yh = C.curva("hamming")
    a.semilogy(xh, yh, "s-", ms=3, color=G1, mfc="white", label="Hamming (72, 64) SECDED, dura (modelo 37a)")
    x1, y1 = C.curva("q1")
    a.semilogy(x1, y1, "^-", ms=3, color=G1, label="convolucional K = 7, dura (modelo 37b, Q = 1)")
    x3, y3 = C.curva("q3")
    a.semilogy(x3, y3, "o-", ms=3, color="k", mfc="white", label="convolucional K = 7, blanda (modelo 37b, Q = 3)")
    eu = np.linspace(2, 7, 100)
    a.semilogy(eu, C.cota_union(eu), "k--", lw=0.7, label="cota de la unión, blanda sin cuantificar")
    a.axvline(0, color=G1, lw=0.6, ls=":")
    a.text(0.1, 2e-3, "Shannon, R = 1/2: 0 dB", rotation=90, fontsize=7)
    a.axhline(1e-5, color=G2, lw=0.5)
    e5 = C.ebn0_sin_codigo()
    gan = []
    for x, et in ((C.ebn0_para(x3, y3), "blanda"), (C.ebn0_para(x1, y1), "dura")):
        a.annotate("", (x, 1e-5), (e5, 1e-5), arrowprops={"arrowstyle": "<->", "lw": 0.6})
        gan.append(f"{et}, {coma(round(e5 - x, 1))} dB")
    a.text(0.5, 3e-7, "ganancia a 10⁻⁵ (flechas):\n" + "; ".join(gan), fontsize=7)
    a.set_ylim(1e-7, 0.5)
    a.set_xlim(-0.3, 11)
    a.set_xlabel("Eb/N0 (dB), energía por bit de información")
    a.set_ylabel("BER de los bits de información")
    a.legend(loc="upper center", bbox_to_anchor=(0.45, -0.17), ncol=2, fontsize=7, handlelength=2.2,
             columnspacing=1.0)
    guardar(fig, "ber")


@figura
def mapa_shannon():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    R = np.linspace(0.02, 1.2, 300)
    a.plot(R, 10 * np.log10(C.ebn0_shannon(R)), "k", label="límite de Shannon (cualquier BER)")
    a.fill_between(R, -2, 10 * np.log10(C.ebn0_shannon(R)), color=G3)
    x3, y3 = C.curva("q3")
    x1, y1 = C.curva("q1")
    xh, yh = C.curva("hamming")
    puntos = ((1.0, C.ebn0_sin_codigo(), "sin código"), (64 / 72, C.ebn0_para(xh, yh), "Hamming (72, 64)"),
              (0.5, C.ebn0_para(x1, y1), "K = 7, dura"), (0.5, C.ebn0_para(x3, y3), "K = 7, blanda"))
    for r, v, et in puntos:
        a.plot([r], [v], "ko", ms=3.5)
        a.plot([r, r], [10 * math.log10(float(C.ebn0_shannon(r))), v], color=G1, lw=0.6, ls=":")
        a.text(r + 0.025, v, f"{et}: {coma(round(v, 1))} dB", va="center", fontsize=7)
    a.text(0.05, -1.4, "imposible", fontsize=7)
    a.set_xlim(0, 1.45)
    a.set_ylim(-2, 11)
    a.set_xlabel("tasa R (bits de información por símbolo BPSK)")
    a.set_ylabel("Eb/N0 para BER = 10⁻⁵ (dB)")
    a.legend(loc="upper left")
    guardar(fig, "mapa-shannon")


@figura
def rastreo():
    b = C.ber_sim()["rastreo"]
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    for (e, v), est in zip(b.items(), ("o-", "s-", "^-")):
        D = np.array([int(k) for k in v])
        a.semilogy(D, list(v.values()), est, ms=3, color="k", mfc="white", label=f"Eb/N0 = {coma(float(e))} dB")
    a.axvline(5 * VIT.K, color=G1, ls="--", lw=0.6)
    a.text(5 * VIT.K + 1, 2e-2, "5K = 35", fontsize=7)
    a.set_xlabel("profundidad de rastreo D (pasos)")
    a.set_ylabel("BER")
    a.legend(loc="upper right")
    guardar(fig, "rastreo")


@figura
def supervivientes():
    """Izquierda: los 64 supervivientes de una trama del modelo de 37b; derecha: cuántos estados distintos
    quedan al rastrear hacia atrás, en media sobre 40 tramas por Eb/N0."""
    rng = random.Random(11)
    T = 90
    cam = C.rastrea_todos(C.trama_con_ruido(rng, T, 2.0), T)
    fusion = max(t for t in range(T + 1) if len(set(cam[:, t])) == 1)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), gridspec_kw={"width_ratios": [1.3, 1]})
    for c in cam:
        a.plot(range(T + 1), c, color="k", lw=0.3, alpha=0.45)
    a.axvline(fusion, color=G1, ls="--", lw=0.6)
    a.text(fusion - 1, 74, f"se funden {T - fusion} pasos atrás", ha="right", fontsize=7)
    a.set_xlim(T - 70, T + 1)
    a.set_ylim(-2, 80)
    a.set_xlabel(f"paso n (rastreo desde n = {T}, 2 dB)")
    a.set_ylabel("estado")
    for e, est in ((2.0, "o-"), (3.0, "s-"), (4.0, "^-")):
        cuenta = np.zeros(61)
        for _ in range(40):
            c = C.rastrea_todos(C.trama_con_ruido(rng, 100, e), 100)
            cuenta += [len(set(c[:, 100 - d])) for d in range(61)]
        b.semilogy(range(61), cuenta / 40, est, ms=2, markevery=6, color="k", mfc="white",
                   label=f"{coma(e)} dB")
    b.axvline(5 * VIT.K, color=G1, ls="--", lw=0.6)
    b.set_xlabel("pasos hacia atrás")
    b.set_ylabel("estados distintos (media)")
    b.legend(loc="upper right")
    guardar(fig, "supervivientes")
    return T - fusion


@figura
def reed_solomon():
    fig, a = plt.subplots(figsize=(5.4, 2.4))
    ps = np.logspace(-4, -0.7, 200)
    for k, est in ((247, ":"), (239, "-."), (223, "-"), (191, "--")):
        t = (255 - k) // 2
        a.loglog(ps, np.maximum(C.p_bloque(255, t, ps), 1e-30), est, color="k" if k == 223 else G1,
                 label=f"RS(255, {k}): t = {t}")
    a.loglog(ps, 1 - (1 - ps) ** 223, color=G2, lw=0.6, label="223 bytes sin código")
    a.set_ylim(1e-15, 1)
    a.set_xlabel("probabilidad de error de un símbolo (byte) a la entrada")
    a.set_ylabel("bloque no corregible")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "reed-solomon")


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_viterbi():
    fig, a = plt.subplots(figsize=(5.4, 2.7))
    a.set_xlim(0, 13.2)
    a.set_ylim(0, 6.0)
    a.axis("off")
    a.text(0.0, 4.1, "r₀, r₁\n(Q bits)", va="center", fontsize=7)
    flecha(a, 0.95, 4.1, 1.2, 4.1)
    caja(a, 1.2, 3.4, 1.8, 1.4, "4 métricas\nde rama\nλ₀₀ … λ₁₁", fs=7)
    flecha(a, 3.0, 4.1, 3.4, 4.1)
    caja(a, 3.4, 3.2, 2.6, 1.8, "64 ACS:\nsuma, compara\n(módulo 2ᵂ)\ny elige", gris="0.93", fs=7)
    registro(a, 6.15, 4.2, 0.8)
    flecha(a, 6.0, 4.6, 6.15, 4.6)
    a.plot([6.33, 6.6, 6.6, 4.7], [4.6, 4.6, 5.4, 5.4], "k", lw=0.7)
    flecha(a, 4.7, 5.4, 4.7, 5.0)
    a.text(6.75, 5.3, "métricas, 64 × W: el lazo\ndel camino crítico", fontsize=7, va="center")
    flecha(a, 6.0, 3.5, 7.4, 3.5)
    a.text(6.7, 3.0, "64 decisiones", ha="center", fontsize=7)
    caja(a, 7.4, 3.1, 2.0, 1.4, "BRAM\n2ᴬ × 64 bits", gris="0.85", fs=7)
    flecha(a, 9.4, 3.8, 9.9, 3.8)
    caja(a, 9.9, 3.1, 1.8, 1.4, "dout:\nmux 64:1\ndout[s]", fs=7)
    flecha(a, 10.8, 3.1, 10.8, 2.4)
    caja(a, 9.9, 1.0, 1.8, 1.4, "estado s\n(K − 1 bits)\ns ← 2s + d", fs=7)
    a.plot([9.9, 9.65, 9.65, 9.9], [1.7, 1.7, 3.4, 3.4], "k", lw=0.7)
    flecha(a, 11.7, 1.7, 12.1, 1.7)
    a.text(12.15, 1.7, "bit_sal\n= s₅", fontsize=7, va="center")
    caja(a, 7.4, 1.0, 2.0, 1.4, "rastreo:\nptr ← ptr − 1\ndesde t − 1", fs=7)
    flecha(a, 8.4, 2.4, 8.4, 3.1)
    a.text(0.1, 0.35, "avance: un paso del enrejado por ciclo; rastreo, tras fin: un bit por ciclo, de la última "
           "posición a la primera", fontsize=7)
    guardar(fig, "arquitectura-viterbi", comas=False)


@figura
def arquitectura_hamming():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    a.set_xlim(0, 12.6)
    a.set_ylim(0, 5.2)
    a.axis("off")
    a.text(0.0, 4.2, "dato\n64", va="center", fontsize=7)
    flecha(a, 0.6, 4.2, 0.9, 4.2)
    caja(a, 0.9, 3.7, 2.0, 1.0, "colocación:\nsolo cables", fs=7)
    flecha(a, 2.9, 4.2, 3.3, 4.2)
    caja(a, 3.3, 3.7, 2.4, 1.0, "7 árboles XOR\n(máscaras de H)", gris="0.93", fs=7)
    flecha(a, 5.7, 4.2, 6.1, 4.2)
    caja(a, 6.1, 3.7, 1.9, 1.0, "XOR de todo:\nparidad global", fs=7)
    registro(a, 8.15, 3.7, 1.0)
    flecha(a, 8.33, 4.2, 8.8, 4.2)
    a.text(8.85, 4.2, "pal (72)", va="center", fontsize=7)
    a.text(0.0, 1.9, "recibida\n72", va="center", fontsize=7)
    flecha(a, 0.9, 1.9, 1.2, 1.9)
    caja(a, 1.2, 1.2, 2.1, 1.4, "7 árboles XOR:\nsíndrome s\n+ paridad global", gris="0.93", fs=7)
    flecha(a, 3.3, 1.9, 3.7, 1.9)
    caja(a, 3.7, 1.2, 2.2, 1.4, "decisión:\nuno = pg y s < 72\ndos = el resto ≠ 0", fs=7)
    flecha(a, 5.9, 1.9, 6.3, 1.9)
    caja(a, 6.3, 1.2, 2.0, 1.4, "decodificador\n7 → 72 y XOR:\ninvierte el bit s", fs=7)
    registro(a, 8.45, 1.2, 1.4)
    flecha(a, 8.63, 2.3, 9.1, 2.3)
    flecha(a, 8.63, 1.5, 9.1, 1.5)
    a.text(9.15, 2.3, "corregido (64)", va="center", fontsize=7)
    a.text(9.15, 1.5, "err_simple, err_doble", va="center", fontsize=7)
    a.text(0.1, 0.4, "codificador arriba, decodificador abajo; un registro (rectángulo gris) en cada salida", fontsize=7)
    guardar(fig, "arquitectura-hamming", comas=False)


# ---------------------------------------------------------------- diagrama de tiempos
@figura
def ondas_viterbi():
    ondas.dibujar("37b-viterbi-rastreo", PNG / "37-ondas-viterbi.png",
                  [("clk", "reloj"), ("inicio", "bit"), ("val_ent", "bit"), ("r0", "bus"), ("r1", "bus"),
                   ("fin", "bit"), ("ocupado", "bit"), ("val_sal", "bit"), ("pos_sal", "bus"),
                   ("bit_sal", "bit")], desde=0, hasta=30, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        r = FIG[nombre.replace("-", "_")]()
        print("ok", nombre, r if r is not None else "")
