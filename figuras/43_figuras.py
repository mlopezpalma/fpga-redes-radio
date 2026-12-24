"""Figuras grandes del capítulo 43: arquitecturas, espectros del modelo, SFDR, dither, error del CORDIC y los
diagramas de tiempos de las trazas del banco (evidencia/trazas/43a-nco-arranque.json y 43b-cordic-latencia.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/38-<nombre>.png.
Uso: python figuras/43_figuras.py [nombre ...]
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

from calculos import cap43 as C  # noqa: E402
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
    fig.savefig(PNG / f"43-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- diagramas de bloques
def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, lado="arriba"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2, y0 + (0.12 if lado == "arriba" else -0.22), texto, ha="center", fontsize=7)


@figura
def arquitectura_nco():
    fig, a = plt.subplots(figsize=(5.4, 2.3))
    a.set_xlim(0, 12.6)
    a.set_ylim(0.2, 4.6)
    a.axis("off")
    a.text(0.0, 3.0, "FCW", va="center", fontsize=7)
    flecha(a, 0.75, 3.0, 1.0, 3.0)
    caja(a, 1.0, 2.6, 1.0, 0.8, "+", fs=9)
    registro(a, 2.25, 2.6, 0.8)
    flecha(a, 2.0, 3.0, 2.25, 3.0)
    a.plot([2.43, 2.75, 2.75, 1.5], [3.0, 3.0, 2.3, 2.3], "k", lw=0.7)
    flecha(a, 1.5, 2.3, 1.5, 2.6)
    a.text(1.0, 1.95, "fase, N bits: desborda = mod 2π", fontsize=7)
    flecha(a, 2.75, 3.0, 3.35, 3.0)
    a.text(2.9, 3.12, "P", fontsize=7)
    caja(a, 3.35, 2.2, 1.9, 1.6, "2 bits altos:\ncuadrante;\nespejo ~k", fs=7)
    registro(a, 5.4, 2.2, 1.6)
    flecha(a, 5.58, 3.0, 5.95, 3.0)
    caja(a, 5.95, 2.2, 2.0, 1.6, "BRAM: cuarto\nde onda, 2ᴾ⁻²\npalabras de A−1", gris="0.9", fs=7)
    registro(a, 8.1, 2.2, 1.6)
    flecha(a, 8.28, 3.0, 8.65, 3.0)
    caja(a, 8.65, 2.2, 1.6, 1.6, "cambia el\nsigno en los\ncuadrantes\n2 y 3", fs=7)
    registro(a, 10.4, 2.2, 1.6)
    flecha(a, 10.58, 3.4, 11.15, 3.4)
    flecha(a, 10.58, 2.6, 11.15, 2.6)
    a.text(11.2, 3.4, "seno", va="center", fontsize=7)
    a.text(11.2, 2.6, "coseno", va="center", fontsize=7)
    for x, tx in ((1.6, "etapa 1\nacumulador"), (4.3, "etapa 2\ndirección"), (6.95, "etapa 3\nlectura"),
                  (9.45, "etapa 4\nsigno")):
        a.text(x, 4.2, tx, ha="center", fontsize=7)
    a.text(6.3, 1.2, "rectángulo gris = registro; latencia de 4 ciclos de la fase a la salida", ha="center",
           fontsize=7)
    a.text(6.3, 0.55, "el coseno lee la misma tabla con la fase + 2ᴾ⁻² (π/2): BRAM de doble puerto",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-nco", comas=False)


@figura
def arquitectura_cordic():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 11.8)
    a.set_ylim(0, 5)
    a.axis("off")
    caja(a, 0.1, 1.6, 1.75, 2.2, "prerrotación\nsi |z| ≥ π/2:\nx, y → −x, −y\nz → z ± π", fs=7)
    registro(a, 1.95, 1.6, 2.2)
    xs = [2.5, 5.0, 7.85]
    for j, (x, i) in enumerate(zip(xs, ("0", "1", "n−1"))):
        caja(a, x, 3.2, 1.85, 0.6, f"x − d·(y ≫ {i})", fs=7)
        caja(a, x, 2.4, 1.85, 0.6, f"y + d·(x ≫ {i})", fs=7)
        caja(a, x, 1.6, 1.85, 0.6, f"z − d·α({i})", fs=7)
        registro(a, x + 1.95, 1.6, 2.2)
        a.text(x + 0.92, 4.2, f"etapa {i}", ha="center", fontsize=7)
        flecha(a, x - 0.45, 2.7, x, 2.7)
    a.text(7.35, 2.7, "…", fontsize=12, ha="center", va="center")
    caja(a, 10.45, 1.6, 1.3, 2.2, "redondeo:\nquita los\nG bits", fs=7)
    flecha(a, 9.98, 2.7, 10.45, 2.7)
    a.text(5.5, 0.95, "d = +1 si z ≥ 0 y −1 si z < 0 (signo de z: un bit, sin multiplicador)", ha="center",
           fontsize=7)
    a.text(5.5, 0.4, "αᵢ = atan 2⁻ⁱ es una constante de cada etapa; ≫ i son cables desplazados, no lógica",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-cordic", comas=False)


# ---------------------------------------------------------------- espectros
def dibuja_espectro(a, f, titulo, L):
    n = 1 << 16
    s, c = C.nco_vec(f, n)
    d, k0 = C.espectro(s, c)
    fr = np.fft.fftshift(np.fft.fftfreq(n))
    a.plot(fr, np.fft.fftshift(np.maximum(d, -160)), color="k", lw=0.4)
    teo = C.espurio_teorico(12, L)
    a.axhline(teo, color=G1, ls="--", lw=0.6)
    a.text(0.5, teo + 4, f"−6,02P + 20 log((π/L)/sen(π/L)) = {coma(round(teo, 2))} dBc", ha="right", fontsize=7)
    fo = k0 / n
    fe = (f % (1 << 20)) / (1 << 20)
    for k in (1, -1):
        x = ((fo + k * fe + 0.5) % 1) - 0.5
        a.plot(x, teo - 12, "^", color="k", ms=4, mfc="white")
    a.set_ylim(-165, 12)
    a.set_xlim(-0.5, 0.5)
    a.set_ylabel("dBc")
    a.set_title(titulo, fontsize=7.5)


@figura
def espectro_nco():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.6), sharex=True)
    dibuja_espectro(a, C.fcw_con_L(12, 16), f"FCW = 0x{C.fcw_con_L(12, 16):08X}: L = 16", 16)
    dibuja_espectro(b, C.fcw_con_L(12, 2), f"FCW = 0x{C.fcw_con_L(12, 2):08X}: L = 2 (el peor caso)", 2)
    b.set_xlabel("frecuencia / f_clk (señal compleja coseno + j·seno, 2¹⁶ muestras)")
    guardar(fig, "espectro-nco")


@figura
def sfdr_p():
    from importlib import import_module
    g = import_module("43_graficas")
    Ps = np.arange(6, 15)
    fig, a = plt.subplots(figsize=(5.0, 2.4))
    a.plot(Ps, 6.0206 * Ps, "-", color="k", lw=0.6, label="6,02·P")
    a.plot(Ps, 6.0206 * Ps - 3.92, "--", color=G1, lw=0.6, label="6,02·P − 3,92 (cota del peor caso)")
    for L, m, et in ((2, "s", "L = 2"), (4, "^", "L = 4"), (1 << 20, "o", "L ≥ 16")):
        a.plot(Ps, g.sfdr_p(L, Ps), "k" + m, ms=3.5, mfc="white" if L != 1 << 20 else "k", label=f"medido, {et}")
    a.set_xlabel("bits de fase P (A = 24 bits, para que la amplitud no estorbe)")
    a.set_ylabel("SFDR (dB)")
    a.legend(ncol=2)
    guardar(fig, "sfdr-p")


@figura
def dither():
    n = 1 << 16
    f = C.fcw_con_L(12, 16)
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.6), sharex=True)
    for ax, con, tit in ((a, False, "43a: sin dither"), (b, True, "43c: dither de 20 bits con un LFSR de 32 bits")):
        s, c = C.DITHER.nco(f, n, dither=con)
        d, k0 = C.espectro(s, c)
        e, _ = C.peor_espurio(d, k0)
        fr = np.fft.fftshift(np.fft.fftfreq(n))
        ax.plot(fr, np.fft.fftshift(np.maximum(d, -160)), color="k", lw=0.3)
        ax.axhline(e, color=G1, ls="--", lw=0.6)
        ax.text(-0.49, e + 4, f"peor espurio {coma(round(e, 1))} dBc", fontsize=7)
        ax.set_ylim(-165, 12)
        ax.set_ylabel("dBc")
        ax.set_title(tit, fontsize=7.5)
    b.set_xlabel("frecuencia / f_clk (P = 12, A = 16, 2¹⁶ muestras del modelo)")
    guardar(fig, "dither")


@figura
def cordic_error():
    n = np.arange(4, 21)
    fig, a = plt.subplots(figsize=(5.0, 2.5))
    a.semilogy(n, (2 ** 15 - 1) * np.arctan(2.0 ** -(n - 1)), "-", color=G1, lw=1.2,
               label=r"A·atan $2^{-(n-1)}$ (convergencia)")
    for g, m in ((0, "s"), (2, "^"), (4, "o"), (6, "D")):
        e = [C.cordic_error(16, i, g, paso=32) if g else C.cordic_error_sin_guarda(i, paso=32) for i in n]
        a.semilogy(n, e, "k" + m + "-", ms=3, lw=0.5, mfc="white", label=f"medido, G = {g}")
    a.axhline(0.5, color="k", ls=":", lw=0.6)
    a.text(4.2, 0.55, "½ LSB", fontsize=7)
    a.set_xlabel("iteraciones n (W = 16, amplitud A = 32 767)")
    a.set_ylabel("error máximo (LSB)")
    a.legend(ncol=2)
    a.xaxis.set_major_locator(plt.MaxNLocator(integer=True))
    guardar(fig, "cordic-error")


def _sin_guarda(iter_):
    """G = 0: el modelo exige G ≥ 1 por el redondeo; sin guarda se trunca, como un diseño ingenuo."""
    w, a = 16, (1 << 15) - 1
    x0 = round(a / C.CORDIC.ganancia(iter_))
    e = 0.0
    for k in range(0, 1 << w, 32):
        x, y, z = x0, 0, k
        m = 1 << w
        if ((z >> (w - 1)) ^ (z >> (w - 2))) & 1:
            x, y, z = -x, -y, z ^ (1 << (w - 1))
        z = z - m if z >> (w - 1) else z
        for i in range(iter_):
            at = C.CORDIC.atan_w(i, w)
            if z >= 0:
                x, y, z = x - (y >> i), y + (x >> i), z - at
            else:
                x, y, z = x + (y >> i), y - (x >> i), z + at
        th = 2 * math.pi * k / m
        e = max(e, abs(y - a * math.sin(th)), abs(x - a * math.cos(th)))
    return e


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_nco():
    ondas.dibujar("43a-nco-arranque", PNG / "43-ondas-nco.png",
                  [("clk", "reloj"), ("rst", "bit"), ("fase", "analogica"), ("seno", "analogica"),
                   ("coseno", "analogica")], desde=0, hasta=22, ancho_in=5.2)


@figura
def ondas_cordic():
    ondas.dibujar("43b-cordic-latencia", PNG / "43-ondas-cordic.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("z_ent", "bus"), ("val_sal", "bit"),
                   ("x_sal", "bus"), ("y_sal", "bus")], desde=0, hasta=28, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
