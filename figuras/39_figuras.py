"""Figuras grandes del capítulo 39: el lazo FOC, las arquitecturas de 39a y 39b, la simulación del lazo con los
modelos bit a bit, la familia de ciclos de trabajo de la SVPWM, la conmutación en seis pasos y los diagramas de
tiempos de las trazas del banco (evidencia/trazas/39a-clarke-park-giro.json y 39b-svpwm-periodo.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/34-<nombre>.png.
Uso: python figuras/39_figuras.py [nombre ...]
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

from calculos import cap39 as C  # noqa: E402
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
    fig.savefig(PNG / f"39-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1, texto=None, dx=0.0, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2 + dx, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=7)


def lienzo(w, h, xl, yl):
    fig, a = plt.subplots(figsize=(w, h))
    a.set_xlim(0, xl)
    a.set_ylim(0, yl)
    a.axis("off")
    return fig, a


# ---------------------------------------------------------------- diagramas de bloques
@figura
def lazo_foc():
    fig, a = lienzo(5.4, 2.9, 14.0, 6.4)
    a.text(0.0, 4.95, "$i_d^*$ = 0", va="center", fontsize=7)
    a.text(0.0, 3.75, "$i_q^*$", va="center", fontsize=7)
    caja(a, 1.5, 4.55, 1.2, 0.8, "PI d")
    caja(a, 1.5, 3.35, 1.2, 0.8, "PI q")
    flecha(a, 0.95, 4.95, 1.5, 4.95)
    flecha(a, 0.5, 3.75, 1.5, 3.75)
    caja(a, 3.5, 3.35, 1.5, 2.0, "Park\ninversa\n(CORDIC\n+θ)", gris="0.92", fs=7)
    flecha(a, 2.7, 4.95, 3.5, 4.95, "$v_d$")
    flecha(a, 2.7, 3.75, 3.5, 3.75, "$v_q$")
    caja(a, 5.8, 3.35, 1.4, 2.0, "SVPWM\n(39b)", gris="0.92", fs=7)
    flecha(a, 5.0, 4.7, 5.8, 4.7, "$v_\\alpha$")
    flecha(a, 5.0, 4.0, 5.8, 4.0, "$v_\\beta$", dy=-0.32)
    caja(a, 8.3, 3.35, 1.5, 2.0, "puente\ntrifásico", fs=7)
    flecha(a, 7.2, 4.35, 8.3, 4.35, "3 PWM", dy=0.15)
    caja(a, 11.0, 3.35, 1.5, 2.0, "motor\nPMSM", fs=7)
    flecha(a, 9.8, 4.35, 11.0, 4.35, "a, b, c", dy=0.15)
    # realimentación
    caja(a, 8.3, 0.55, 1.5, 1.5, "ADC de\ncorriente", fs=7)
    caja(a, 11.0, 0.55, 1.5, 1.5, "encoder", fs=7)
    flecha(a, 9.05, 3.35, 9.05, 2.05)
    flecha(a, 11.75, 3.35, 11.75, 2.05)
    caja(a, 3.5, 0.55, 3.2, 1.5, "Clarke y Park (39a)\nCORDIC −θ", gris="0.92", fs=7)
    flecha(a, 8.3, 1.3, 6.7, 1.3, "$i_a$, $i_b$", dy=0.12)
    a.plot([11.75, 11.75, 13.4, 13.4, 5.1], [0.55, 0.25, 0.25, 2.7, 2.7], "k", lw=0.7)
    a.text(13.3, 2.85, "θ eléctrico", fontsize=7, ha="right")
    flecha(a, 5.1, 2.7, 5.1, 2.05)
    a.plot([5.1, 4.25], [2.7, 2.7], "k", lw=0.7)
    flecha(a, 4.25, 2.7, 4.25, 3.35)
    a.plot([3.5, 1.2, 1.2], [1.6, 1.6, 4.75], "k", lw=0.7)
    a.plot([3.5, 0.75, 0.75], [1.0, 1.0, 3.55], "k", lw=0.7)
    flecha(a, 1.2, 4.75, 1.5, 4.75)
    flecha(a, 0.75, 3.55, 1.5, 3.55)
    a.text(2.4, 1.72, "$i_d$ medida", fontsize=7, ha="center")
    a.text(2.4, 1.12, "$i_q$ medida", fontsize=7, ha="center")
    a.text(7.0, 6.05, "en la FPGA: PI, transformadas y SVPWM; fuera: puente, motor y sensores", ha="center",
           fontsize=7)
    a.text(2.1, 5.55, "error = ref − medida", ha="center", fontsize=7)
    guardar(fig, "lazo-foc", comas=False)


@figura
def arquitectura_39a():
    fig, a = lienzo(5.4, 2.5, 12.6, 5.0)
    a.text(0.0, 3.6, "ia", va="center", fontsize=7)
    a.text(0.0, 2.6, "ib", va="center", fontsize=7)
    a.text(0.0, 1.0, "θ", va="center", fontsize=7)
    caja(a, 0.6, 3.25, 1.7, 0.7, "× K", gris="0.9", fs=7)
    caja(a, 0.6, 2.2, 1.7, 0.8, "ia + 2·ib\n× K/√3", gris="0.9", fs=7)
    flecha(a, 0.3, 3.6, 0.6, 3.6)
    flecha(a, 0.3, 2.6, 0.6, 2.6)
    registro(a, 2.45, 2.2, 1.75)
    caja(a, 2.95, 2.2, 1.8, 1.75, "redondeo\ny saturación\na W bits", fs=7)
    flecha(a, 2.63, 3.1, 2.95, 3.1)
    caja(a, 2.95, 0.65, 1.8, 0.7, "−θ", fs=7)
    a.plot([0.3, 2.45], [1.0, 1.0], "k", lw=0.7)
    registro(a, 2.45, 0.65, 0.7)
    flecha(a, 2.63, 1.0, 2.95, 1.0)
    registro(a, 4.9, 0.65, 3.3)
    flecha(a, 4.75, 3.1, 4.9, 3.1)
    flecha(a, 4.75, 1.0, 4.9, 1.0)
    caja(a, 5.4, 0.65, 4.6, 3.3, "entran (K·iα, K·iβ) y −θ\n\nCORDIC de 43b en modo rotación\n"
         "(hdl/43b-cordic, sin copiar)\nprerrotación + 16 etapas + redondeo\nlatencia ITER + 2 = 18 ciclos",
         gris="0.95", fs=7)
    flecha(a, 5.08, 3.1, 5.4, 3.1)
    flecha(a, 5.08, 1.0, 5.4, 1.0)
    flecha(a, 10.0, 3.1, 10.7, 3.1)
    flecha(a, 10.0, 1.6, 10.7, 1.6)
    a.text(10.8, 3.1, "id", va="center", fontsize=7)
    a.text(10.8, 1.6, "iq", va="center", fontsize=7)
    for x, tx in ((1.45, "etapa 1\nproductos (DSP)"), (3.85, "etapa 2\nClarke"), (7.7, "etapas 3 a 20\nPark")):
        a.text(x, 4.35, tx, ha="center", fontsize=7)
    a.text(6.3, 0.1, "Clarke multiplica ya por K = 0,6073: el CORDIC sale con la amplitud correcta",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-39a", comas=False)


@figura
def arquitectura_39b():
    fig, a = lienzo(5.4, 2.7, 14.8, 5.4)
    a.text(0.0, 3.7, "vα", va="center", fontsize=7)
    a.text(0.0, 2.7, "vβ", va="center", fontsize=7)
    caja(a, 0.45, 2.35, 1.25, 0.7, "× √3/2", gris="0.9", fs=7)
    flecha(a, 0.3, 2.7, 0.45, 2.7)
    a.plot([0.3, 1.8], [3.7, 3.7], "k", lw=0.7)
    registro(a, 1.8, 2.35, 1.7)
    caja(a, 2.15, 2.35, 1.45, 1.7, "Clarke\ninversa:\nva, vb, vc", fs=7)
    registro(a, 3.7, 2.35, 1.7)
    caja(a, 4.05, 2.35, 1.1, 1.7, "máx\ny mín", fs=7)
    registro(a, 5.25, 2.35, 1.7)
    caja(a, 5.6, 2.35, 3.5, 1.7, "v0 = −(máx + mín)/2\nc = M/2 + (v + v0)/2ˢ\nsaturado entre 0 y M", fs=7)
    registro(a, 9.2, 2.35, 1.7)
    a.text(9.29, 4.25, "ca, cb, cc", ha="center", fontsize=7)
    caja(a, 9.75, 2.35, 1.6, 1.7, "registros\nsombra:\ncargan al\nempezar", fs=7)
    caja(a, 9.45, 0.3, 2.15, 1.4, "portadora\n0 … M−1 … 0", gris="0.9", fs=7)
    caja(a, 12.0, 1.4, 2.0, 1.8, "compara-\nción y\nregistro", fs=7)
    flecha(a, 11.35, 3.2, 12.0, 2.8)
    flecha(a, 11.5, 1.0, 12.0, 1.8)
    flecha(a, 14.0, 2.3, 14.75, 2.3)
    a.text(13.0, 3.55, "pwm_a, b, c", fontsize=7, ha="center")
    for x, tx in ((1.05, "etapa 1"), (2.9, "etapa 2"), (4.6, "etapa 3"), (7.35, "etapa 4")):
        a.text(x, 4.6, tx, ha="center", fontsize=7)
    a.text(4.6, 1.2, "M = 2ᴮ. Sin sectores, divisiones ni tablas:\nun producto por constante, sumas y "
           "comparaciones", ha="center", fontsize=7)
    guardar(fig, "arquitectura-39b", comas=False)


# ---------------------------------------------------------------- simulación del lazo
@figura
def simulacion_foc():
    s = C.simula_foc()
    t = s["t"] * 1e3
    fig, (a, b, c) = plt.subplots(3, 1, figsize=(5.4, 4.6), gridspec_kw={"height_ratios": [1, 1, 1]})
    a.plot(t, s["iq"], color="k", label="$i_q$")
    a.plot(t, s["id"], color=G1, label="$i_d$")
    a.plot(t, s["ref"], color="k", ls=":", lw=0.7, label="$i_q^*$")
    a.set_ylabel("corriente (A)")
    a.set_xlim(0, 80)
    a.set_ylim(-0.5, 3.8)
    a.legend(loc="upper right", ncol=3)
    b.plot(t, s["rpm"] / 1000, color="k", label="velocidad (miles de rpm)")
    b.plot(t, s["vmod"] * 3, color=G1, ls="--", label="|v| / ($V_{dc}/\\sqrt{3}$), ×3")
    b.set_xlim(0, 80)
    b.set_ylim(0, 3.8)
    b.legend(loc="lower right")
    k = (t >= 30) & (t <= 40)
    for nom, ls, col in (("ia", "-", "k"), ("ib", "--", G1), ("ic", ":", "k")):
        c.plot(t[k], s[nom][k], color=col, ls=ls, label=f"$i_{nom[1]}$")
    c.set_xlabel("t (ms)")
    c.set_ylabel("corriente de fase (A)")
    c.set_xlim(30, 40)
    c.set_ylim(-3.4, 4.9)
    c.set_yticks([-2, 0, 2])
    c.legend(loc="upper right", ncol=3)
    guardar(fig, "simulacion-foc")


@figura
def svpwm_familia():
    """Ciclo de trabajo de la rama a (modelo bit a bit de 39b) para cuatro amplitudes."""
    vdc = 1 << 15
    g = np.linspace(0, 360, 361)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3), gridspec_kw={"width_ratios": [1.6, 1]})
    estilos = ((0.5, "-", G1), (0.8, "--", "k"), (1.0, "-", "k"), (1.15, ":", "k"))
    for m, ls, col in estilos:
        r = m * vdc / math.sqrt(3)
        ca = [C.SV.comparaciones(round(r * math.cos(math.radians(x))), round(r * math.sin(math.radians(x))))[0]
              for x in g]
        a.plot(g, np.array(ca) / C.M, color=col, ls=ls, lw=0.9 if m == 1.0 else 0.8, label=f"m = {coma(m)}")
    a.set_xlim(0, 360)
    a.set_xticks(range(0, 361, 60))
    a.set_xlabel("ángulo de la tensión (°)")
    a.set_ylabel("ciclo de trabajo $c_a/2^B$")
    a.set_ylim(-0.05, 1.35)
    a.legend(loc="upper center", ncol=4, fontsize=7)
    # tensión de línea media frente a la pedida
    ms = np.linspace(0, 1.3, 60)
    for x, ls in ((0, "-"), (30, "--")):
        vll = []
        for m in ms:
            r = m * vdc / math.sqrt(3)
            ang = math.radians(x)
            ca, cb, _ = C.SV.comparaciones(round(r * math.cos(ang)), round(r * math.sin(ang)))
            vll.append((ca - cb) / C.M)                        # v_ab media / V_dc
        # pedida: v_ab = (m/√3)·√3·cos(x + 30°) = m·cos(x + 30°)
        b.plot(ms, np.array(vll) / np.cos(math.radians(x + 30)), color="k" if x == 0 else G1,
               ls=ls, label=f"ángulo {x}°")
    b.plot([0, 1.3], [0, 1.3], color=G2, lw=0.5)
    b.axvline(1, color=G2, lw=0.5, ls=":")
    b.set_xlabel("m pedido")
    b.set_ylabel("m obtenido")
    b.set_xlim(0, 1.3)
    b.set_ylim(0, 1.3)
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "svpwm-familia")


@figura
def seis_pasos():
    sol = C._modelo("soluciones/39-e10-seis-pasos")
    g = np.linspace(0, 360, 721)
    fig, axs = plt.subplots(3, 1, figsize=(5.4, 3.6), sharex=True, gridspec_kw={"height_ratios": [1, 1.2, 1.2]})
    a, b, c = axs
    for k, nom in enumerate("abc"):
        h = np.array([sol.hall(x)[k] for x in g])
        a.step(g, h * 0.8 + 2 - 1.1 * k, where="post", color="k", lw=0.8)
        a.text(-8, 2.3 - 1.1 * k, f"H{nom}", ha="right", va="center", fontsize=7)
    a.set_yticks([])
    a.set_ylim(-0.4, 3.0)
    fem = np.array([np.sin(np.radians(g - d)) for d in sol.DESFASE])
    for k, (nom, ls, col) in enumerate(zip("abc", ("-", "--", ":"), ("k", G1, "k"))):
        b.plot(g, fem[k], color=col, ls=ls, label=f"$e_{nom}$")
    b.set_ylabel("fem / pico")
    b.legend(loc="upper right", ncol=3, fontsize=7)
    b.set_ylim(-1.2, 1.6)
    corr = np.zeros((3, len(g)))
    for j, x in enumerate(g):
        h = sol.hall(x)
        alta, baja = sol.TABLA[h[0] * 4 + h[1] * 2 + h[2]]
        corr[alta, j], corr[baja, j] = 1, -1
    for k, (nom, ls, col) in enumerate(zip("abc", ("-", "--", ":"), ("k", G1, "k"))):
        c.step(g, corr[k] * (1 - 0.06 * k), where="post", color=col, ls=ls, label=f"$i_{nom}$")
    c.set_ylabel("corriente / I")
    c.set_ylim(-1.3, 1.7)
    c.legend(loc="upper right", ncol=3, fontsize=7)
    for ax in axs:
        for x in range(30, 360, 60):
            ax.axvline(x, color=G2, lw=0.4)
    c.set_xlim(0, 360)
    c.set_xticks(range(0, 361, 30))
    c.set_xlabel("ángulo eléctrico θ (°)")
    guardar(fig, "seis-pasos")


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_39a():
    ondas.dibujar("39a-clarke-park-giro", PNG / "39-ondas-39a.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("ia", "analogica"), ("ib", "analogica"),
                   ("val_sal", "bit"), ("id", "analogica"), ("iq", "analogica")], desde=0, hasta=50,
                  ancho_in=5.4)


@figura
def ondas_39b():
    ondas.dibujar("39b-svpwm-periodo", PNG / "39-ondas-39b.png",
                  [("portadora", "analogica"), ("pwm_a", "bit"), ("pwm_b", "bit"), ("pwm_c", "bit"),
                   ("pico", "bit")], desde=0, hasta=2 * 2 * C.M, ancho_in=5.4)


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
