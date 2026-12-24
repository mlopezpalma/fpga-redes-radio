"""Gráficas pequeñas del capítulo 19: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap19.py (ciclos que mide el programa de 19b, traza del bus y modelo de 19a).
Salida: png/19-g-<nombre>.png.   Uso: python figuras/19_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap19 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"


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
    fig.savefig(PNG / f"19-g-{nombre}.png", dpi=300)
    plt.close(fig)


@grafica
def cpi_bus():
    """CPI = CPI0 + m·Δ para código de ALU y para el bucle de 19a; puntos medidos en Δ = 3."""
    fig, (a, b) = panel()
    d = np.linspace(0, 6, 50)
    dl = C.delta_bus()
    base_hw = sum(C.CPI_README[x] for x in C.BUCLE_HW) / 8
    a.plot(d, 3 + d, "k", label="ALU seguida (m = 1)")
    a.plot(d, base_hw + 1.5 * d, color=G1, ls="--", label="bucle con 19a (m = 1,5)")
    _, _, a_h, b_h = C.ajuste()
    a.plot([dl], [C.ciclos_alu_con_bus()], "ko", ms=3.5)
    a.plot([dl], [b_h * 4 / 8], "s", mfc="white", mec="k", ms=3.5)
    a.axvline(0, color=G2, lw=0.6)
    a.set_xlabel("Δ (ciclos de más por acceso)")
    a.set_ylabel("CPI")
    a.legend(loc="upper left")
    n, cs, is_, ch, ih = C.medidas()
    x = np.linspace(0, 1900, 10)
    b.plot(x, 4 * x, color=G2, lw=0.8, label="CPI = 4 (README)")
    b.plot(is_, cs, "ko", ms=3, label="software")
    b.plot(ih, ch, "s", mfc="white", mec="k", ms=3, label="con 19a")
    b.set_xlabel("instrucciones (rdinstret)")
    b.set_ylabel("ciclos (rdcycle)")
    b.legend(loc="upper left")
    guardar(fig, "cpi-bus")


@grafica
def wishbone():
    """Bytes por ciclo de n transferencias de 32 bits: clásico con w esperas y segmentado."""
    fig, (a, b) = panel()
    n = np.arange(1, 65)
    for w, est in ((0, "k:"), (1, "k-"), (2, "k--")):
        bpc = 4 * n / C.wishbone_ciclos(n, w)
        a.plot(n, bpc, est)
        a.text(22, bpc[-1] + 0.07, f"clásico, w = {w}", va="bottom", fontsize=7)
    seg = 4 * n / C.wishbone_ciclos(n, segmentado=True)
    a.plot(n, seg, color=G1, lw=1.4)
    a.text(22, seg[21] - 0.15, "segmentado", va="top", fontsize=7, color=G1)
    a.axhline(4 / C.ciclos_alu_con_bus(), color=G2, lw=0.8)
    a.text(22, 4 / C.ciclos_alu_con_bus() + 0.07, "PicoRV32 (búsquedas)", va="bottom", fontsize=7)
    a.set_xlabel("transferencias seguidas n")
    a.set_ylabel("bytes por ciclo")
    a.set_ylim(0, 4.6)
    # una escritura clásica: STB y ACK
    t = np.arange(0, 7)
    stb = [0, 1, 1, 0, 1, 1, 0]
    ack = [0, 0, 1, 0, 0, 1, 0]
    b.step(t, np.array(stb) + 2.2, where="post", color="k")
    b.step(t, np.array(ack) + 0.6, where="post", color="k")
    b.text(-0.3, 2.6, "STB", ha="right", va="center")
    b.text(-0.3, 1.0, "ACK", ha="right", va="center")
    b.vlines(t, 0, 3.3, color=G2, lw=0.4)
    b.annotate("", (3, 3.5), (1, 3.5), arrowprops=dict(arrowstyle="<->", lw=0.6))
    b.text(2, 3.62, "1 + w = 2 ciclos", ha="center", fontsize=7)
    b.set_xlim(-1.5, 6.5)
    b.set_ylim(0, 4.1)
    b.set_yticks([])
    b.set_xlabel("ciclo")
    b.spines["left"].set_visible(False)
    guardar(fig, "wishbone")


@grafica
def bits():
    """Bits con signo de la suma de n productos int8 en el peor caso, con el límite de 32."""
    fig, (a, b) = panel()
    n = 2 ** np.arange(0, 19)
    a.step(n, [C.bits_acumulador(int(k)) for k in n], where="post", color="k")
    a.axhline(32, color=G1, ls="--")
    a.axvline(C.n_max(), color=G2, lw=0.8)
    a.text(C.n_max() / 1.4, 20, f"n = {C.n_max()}", ha="right", fontsize=7)
    a.plot([4], [C.bits_acumulador(4)], "ko", ms=3)
    a.text(8, 16.6, "árbol de 4: 18 bits", fontsize=7)
    a.set_xscale("log", base=2)
    a.set_xlabel("productos sumados n")
    a.set_ylabel("bits con signo")
    # el peor caso: todos −128·−128, frente a valores al azar
    rng = np.random.default_rng(19)
    k = np.arange(1, 257)
    peor = np.cumsum(np.full(256, 16384))
    azar = np.abs(np.cumsum(rng.integers(-128, 128, 256) * rng.integers(-128, 128, 256)))
    b.semilogy(k, peor, "k", label="todo −128 (peor caso)")
    b.semilogy(k, np.maximum(azar, 1), color=G1, lw=0.7, label="int8 al azar")
    b.semilogy(k, 2.0 ** (np.array([C.bits_acumulador(int(x)) for x in k]) - 1), "k:", lw=0.8,
               label="$2^{B-1}$")
    b.set_xlabel("n")
    b.set_ylabel("|suma|")
    b.legend(loc="lower right")
    guardar(fig, "bits")


@grafica
def relu():
    """Salida int8 de la neurona frente al acumulador, para tres desplazamientos."""
    fig, (a, b) = panel()
    acc = np.linspace(-20000, 70000, 2000)
    for s, est in ((6, "k:"), (8, "k-"), (10, "k--")):
        a.plot(acc / 1000, C.relu8(acc, s), est, label=f"s = {s}")
    a.set_xlabel("ACC (miles)")
    a.set_ylabel("RES")
    a.legend(loc="lower right")
    x = np.arange(-6, 40)
    b.step(x, C.relu8(x * 4, 2), where="post", color="k", label="s = 2")
    b.plot(x, np.clip(x, 0, None), color=G2, lw=0.8, label="ACC / 4 exacto")
    b.set_xlabel("ACC / 4")
    b.set_ylabel("RES")
    b.legend(loc="upper left")
    guardar(fig, "relu")


@grafica
def tiempos():
    """Ciclos medidos frente a n con sus rectas de ajuste; detalle de las tallas pequeñas."""
    fig, (a, b) = panel()
    n, cs, _, ch, _ = C.medidas()
    a_s, b_s, a_h, b_h = C.ajuste()
    x = np.linspace(0, 260, 50)
    for ax, xm in ((a, 260), (b, 20)):
        xx = x[x <= xm] if xm > 20 else np.linspace(0, 20, 50)
        ax.plot(xx, a_s + b_s * xx, "k-", lw=0.7)
        ax.plot(xx, a_h + b_h * xx, "k--", lw=0.7)
        sel = n <= xm
        ax.plot(n[sel], cs[sel], "ko", ms=3, label="software")
        ax.plot(n[sel], ch[sel], "s", mfc="white", mec="k", ms=3, label="con 19a")
        ax.set_xlabel("n")
        ax.set_ylabel("ciclos")
    neq = (a_h - a_s) / (b_s - b_h)
    b.axvline(neq, color=G2, lw=0.8)
    b.text(neq + 0.5, 1100, f"n* = {coma(round(neq, 1))}", fontsize=7)
    a.legend(loc="upper left")
    guardar(fig, "tiempos")


@grafica
def limite():
    """Ganancia medida frente a n, el modelo y su asíntota b_s/b_h."""
    fig, (a, b) = panel()
    n, cs, _, ch, _ = C.medidas()
    a_s, b_s, a_h, b_h = C.ajuste()
    x = np.logspace(0, 4, 200)
    a.semilogx(x, C.ganancia(x, a_s, b_s, a_h, b_h), "k-", lw=0.8, label="modelo")
    a.semilogx(n, cs / ch, "ko", ms=3, label="medida")
    a.axhline(b_s / b_h, color=G1, ls="--", lw=0.8)
    a.axhline(1, color=G2, lw=0.6)
    a.text(1.2, b_s / b_h + 0.12, f"$S_\\infty$ = {coma(round(b_s / b_h, 2))}", fontsize=7)
    a.set_xlabel("n")
    a.set_ylabel("ganancia S")
    a.legend(loc="lower right")
    # sensibilidad: S∞ frente al coste por elemento del acelerador
    bh = np.linspace(2, 60, 100)
    b.plot(bh, b_s / bh, "k")
    b.plot([b_h], [b_s / b_h], "ko", ms=3)
    b.axhline(1, color=G2, lw=0.6)
    b.set_xlabel("$b_h$ (ciclos por elemento)")
    b.set_ylabel("$S_\\infty$")
    guardar(fig, "limite")


@grafica
def techo():
    """Techo de la ganancia según los carriles por palabra, y reparto de una iteración."""
    fig, (a, b) = panel()
    _, b_s, _, b_h = C.ajuste()
    it = b_h * C.CARRILES
    L = np.array([1, 2, 4, 8, 16, 32])
    a.loglog(L, b_s / (it / L), "ko-", ms=3)
    a.set_xticks(L)
    a.set_xticklabels([str(v) for v in L])
    a.plot([4], [b_s / b_h], "o", mfc="white", mec="k", ms=6)
    a.set_xlabel("carriles por palabra L")
    a.set_ylabel("$S_\\infty$")
    base = sum(C.CPI_README[x] for x in C.BUCLE_HW)
    bus = 12 * C.delta_bus()
    resto = it - base - bus
    b.barh([0], [base], color="white", ec="k", lw=0.6)
    b.barh([0], [bus], left=[base], color=G2, ec="k", lw=0.6)
    b.barh([0], [resto], left=[base + bus], color="k", ec="k", lw=0.6)
    b.text(base / 2, 0, f"CPI$_0$: {base}", ha="center", va="center", fontsize=7)
    b.text(base + bus / 2, 0, f"bus: {bus}", ha="center", va="center", fontsize=7)
    b.text(it + 1, 0, f"+{coma(round(resto, 1))}", va="center", fontsize=7)
    b.set_xlim(0, it + 12)
    b.set_ylim(-1, 1)
    b.set_yticks([])
    b.set_xlabel("ciclos de una iteración (4 elementos)")
    b.spines["left"].set_visible(False)
    guardar(fig, "techo")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or GRAFICAS:
        GRAFICAS[nombre.replace("-", "_")]()
