"""Figuras grandes del capítulo 3: arquitecturas, caminos críticos medidos, f_max frente a los segmentos, MTBF y los
diagramas de tiempos de las trazas del banco (evidencia/trazas/03a-horner-e4.json y 03b-sincronizador.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/03-<nombre>.png.
Uso: python figuras/03_figuras.py [nombre ...]
"""
import json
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

from calculos import cap03 as C  # noqa: E402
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
    fig.savefig(PNG / f"03-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7.5):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.18, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


# ---------------------------------------------------------------- arquitecturas
@figura
def arquitectura_horner():
    fig, a = plt.subplots(figsize=(5.4, 2.9))
    a.set_xlim(0, 12)
    a.set_ylim(-0.2, 6.2)
    a.axis("off")
    for fila, (y, S) in enumerate(((3.6, 4), (0.6, 1))):
        a.text(0, y + 1.75, f"ETAPAS = {S}: {S - 1} registros intermedios, latencia {S + 1} ciclos"
               + (" (03a)" if S == 4 else " (03d)"), fontsize=7.5)
        a.text(0, y + 0.5, "x, c", fontsize=7, va="center")
        registro(a, 0.6, y, 1.0)
        x0 = 0.95
        for i in range(4):
            flecha(a, x0, y + 0.5, x0 + 0.25, y + 0.5)
            caja(a, x0 + 0.25, y + 0.1, 1.55, 0.8, f"a·x ≫ 15\n+ c{3 - i}", gris="0.92", fs=7)
            x0 += 1.8
            if S == 4 or i == 3:
                registro(a, x0 + 0.1, y, 1.0)
                x0 += 0.45
            else:
                x0 += 0.1
        flecha(a, x0 - 0.15, y + 0.5, x0 + 0.2, y + 0.5)
        a.text(x0 + 0.25, y + 0.5, "y", va="center", fontsize=7)
    a.text(6, 0.05, "rectángulo gris = registro; cada caja es un DSP (producto) y un sumador de 16 bits",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-horner", comas=False)


@figura
def arquitectura_cdc():
    fig, a = plt.subplots(figsize=(5.4, 3.3))
    a.set_xlim(0, 12)
    a.set_ylim(0, 7.4)
    a.axis("off")
    a.axvline(5.0, color="k", ls="--", lw=0.6)
    a.text(2.4, 7.1, "dominio A (clk)", ha="center", fontsize=7.5)
    a.text(8.4, 7.1, "dominio B (clk_b)", ha="center", fontsize=7.5)
    # nivel
    y = 5.8
    a.text(0, y + 0.3, "nivel_a", fontsize=7, va="center")
    registro(a, 1.1, y, 0.6)
    flecha(a, 1.3, y + 0.3, 5.6, y + 0.3)
    registro(a, 5.6, y, 0.6)
    flecha(a, 5.8, y + 0.3, 6.4, y + 0.3)
    registro(a, 6.4, y, 0.6)
    flecha(a, 6.6, y + 0.3, 7.3, y + 0.3)
    a.text(7.35, y + 0.3, "nivel_b", fontsize=7, va="center")
    a.text(6.1, y + 0.75, "N = 2 biestables (ASYNC_REG)", fontsize=7)
    # pulso
    y = 3.9
    a.text(0, y + 0.3, "pulso_a", fontsize=7, va="center")
    caja(a, 1.0, y, 0.8, 0.6, "⊕", fs=8)
    registro(a, 2.0, y, 0.6)
    a.text(1.4, y - 0.35, "conmuta", fontsize=7, ha="center")
    flecha(a, 1.8, y + 0.3, 2.0, y + 0.3)
    flecha(a, 2.2, y + 0.3, 5.6, y + 0.3)
    registro(a, 5.6, y, 0.6)
    flecha(a, 5.8, y + 0.3, 6.4, y + 0.3)
    registro(a, 6.4, y, 0.6)
    flecha(a, 6.6, y + 0.3, 7.6, y + 0.3)
    registro(a, 7.6, y - 0.9, 0.6)
    a.plot([7.2, 7.2, 7.6], [y + 0.3, y - 0.6, y - 0.6], "k", lw=0.7)
    caja(a, 8.1, y, 0.8, 0.6, "⊕", fs=8)
    a.plot([7.8, 8.5, 8.5], [y - 0.6, y - 0.6, y], "k", lw=0.7)
    flecha(a, 8.9, y + 0.3, 9.4, y + 0.3)
    a.text(9.45, y + 0.3, "pulso_b", fontsize=7, va="center")
    # dato con petición y reconocimiento
    y = 1.5
    a.text(0, y + 0.95, "dato_a", fontsize=7, va="center")
    registro(a, 1.1, y + 0.65, 0.6)
    a.text(1.2, y + 1.45, "dato_r", fontsize=7, ha="center")
    flecha(a, 1.3, y + 0.95, 9.0, y + 0.95)
    registro(a, 9.0, y + 0.65, 0.6)
    flecha(a, 9.2, y + 0.95, 9.7, y + 0.95)
    a.text(9.75, y + 0.95, "dato_b", fontsize=7, va="center")
    a.text(0, y + 0.05, "envia_a", fontsize=7, va="center")
    registro(a, 2.0, y - 0.25, 0.6)
    a.text(2.1, y - 0.55, "pet_a", fontsize=7, ha="center")
    flecha(a, 2.2, y + 0.05, 5.6, y + 0.05)
    registro(a, 5.6, y - 0.25, 0.6)
    registro(a, 6.4, y - 0.25, 0.6)
    flecha(a, 5.8, y + 0.05, 6.4, y + 0.05)
    caja(a, 7.2, y - 0.25, 1.4, 0.6, "flanco:\ncaptura", fs=7)
    flecha(a, 6.6, y + 0.05, 7.2, y + 0.05)
    a.plot([8.6, 9.1, 9.1], [y + 0.05, y + 0.05, y + 0.65], "k", lw=0.7)
    a.text(9.2, y + 0.2, "valido_b", fontsize=7)
    a.plot([7.0, 7.0, 4.0], [y + 0.05, y - 0.9, y - 0.9], "k", lw=0.7)
    registro(a, 3.6, y - 1.2, 0.6)
    registro(a, 2.9, y - 1.2, 0.6)
    flecha(a, 3.6, y - 0.9, 3.1, y - 0.9)
    a.text(2.6, y - 1.0, "reconocimiento\n(N biestables)", fontsize=7, ha="right", va="center")
    a.text(6.0, 0.05, "rectángulo gris = biestable; el dato no se sincroniza: se captura cuando lleva N ciclos quieto",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura-cdc", comas=False)


# ---------------------------------------------------------------- medidas
@figura
def caminos():
    """Desglose del camino crítico de 03d, 03c y 03a en la ECP5 (nextpnr) y en el K26 (Vivado)."""
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 1.9))
    for ax, fam, titulo in ((a, "ecp5", "ECP5 (nextpnr)"), (b, "kria", "K26 (Vivado)")):
        for k, S in enumerate((1, 2, 4)):
            if fam == "ecp5":
                c = C.camino(S)
                partes = (c["cq"], c["logica"] - c["cq"], c["rutado"])
            else:
                v = C.vivado_camino(C.DISENOS[S])
                partes = (v["cq"], v["logica"] - v["cq"], v["rutado"])
            x0 = 0
            for p, g in zip(partes, ("k", "0.55", "0.85")):
                ax.barh(k, p, left=x0, color=g, edgecolor="k", lw=0.4, height=0.6)
                x0 += p
            ax.text(x0 * 1.02, k, f"{coma(round(x0, 2))} ns", va="center", fontsize=7)
        ax.set_yticks([0, 1, 2])
        ax.set_yticklabels(["S = 1", "S = 2", "S = 4"])
        ax.set_xlabel("retardo del camino (ns)")
        ax.set_title(titulo, fontsize=7.5)
        ax.set_xlim(0, ax.get_xlim()[1] * 1.3)
    from matplotlib.patches import Patch
    b.legend(handles=[Patch(fc=g, ec="k", lw=0.4, label=t) for g, t in
                      (("k", "$t_{cq}$"), ("0.55", "lógica"), ("0.85", "rutado"))],
             loc="upper right", fontsize=7, handlelength=1)
    for ax in (a, b):
        ax.xaxis.set_major_formatter(plt.FuncFormatter(coma))
    guardar(fig, "caminos", comas=False)


@figura
def fmax_segmentos():
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    S = np.linspace(0.9, 8, 200)
    for fam, mk, et in (("ecp5", "o", "ECP5 (nextpnr)"), ("kria", "s", "K26 (Vivado, rutado)")):
        t_ov, t_c = C.ajuste_segmentos(fam)
        a.plot(S, 1000 / C.periodo(S, t_ov, t_c), "-" if fam == "ecp5" else "--", color="k", lw=0.7)
        a.plot([1, 2, 4], [C.fmax(s, fam) for s in (1, 2, 4)], mk, ms=4, color="k", mfc="white",
               label=f"{et}: $t_{{ov}}$ = {coma(round(t_ov, 2))} ns, $T_c$ = {coma(round(t_c, 1))} ns")
    for fam, mk, et in (("ice40", "^", "iCE40 (nextpnr no cuenta el DSP)"),):
        a.plot([1, 2, 4], [C.fmax(s, fam) for s in (1, 2, 4)], mk, ms=4, color=G1, label=et)
    a.set_yscale("log")
    a.set_ylim(20, 1000)
    a.set_xlabel("segmentos S de 03d (1), 03c (2) y 03a (4)")
    a.set_ylabel("$f_{max}$ (MHz)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "fmax-segmentos")


@figura
def mtbf_frecuencia():
    tau, tw, _ = C.ajuste_k26()
    sob = C.sobrecarga_k26()[-1]
    fd = 10e6
    f = np.linspace(150e6, 1200e6, 400)
    fig, a = plt.subplots(figsize=(5.2, 2.5))
    for n, est in ((1, ":"), (2, "-"), (3, "--")):
        tr = n * (1 / f - sob)
        m = np.array([C.mtbf(t, tau, tw, x, fd) / C.ANIO if t > 0 else np.nan for t, x in zip(tr, f)])
        a.semilogy(f / 1e6, m, est, color="k", label=f"N = {n}")
    for x in C.mtbf_vivado():
        a.plot(x["fc"] / 1e6, x["anios"], "o", ms=4, mfc="white", color="k")
    a.axhline(1, color=G1, lw=0.6)
    a.text(1210, 1.5, "1 año", fontsize=7, ha="right", va="bottom")
    a.axhline(C.EDAD_UNIVERSO, color=G1, lw=0.6)
    a.text(1210, C.EDAD_UNIVERSO * 1.5, "edad del universo", fontsize=7, ha="right", va="bottom")
    a.set_ylim(1e-12, 1e60)
    a.set_xlabel("frecuencia del reloj de destino $f_c$ (MHz)")
    a.set_ylabel("MTBF (años)")
    a.legend(loc="upper right")
    guardar(fig, "mtbf-frecuencia")


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_horner():
    ondas.dibujar("03a-horner-e4", PNG / "03-ondas-horner.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("x", "bus"), ("val_sal", "bit"), ("y", "bus")],
                  desde=0, hasta=14, ancho_in=5.2, formato="d")


@figura
def ondas_cdc():
    d = json.loads((ondas.TRAZAS / "03b-sincronizador.json").read_text(encoding="utf-8"))
    ta, tb, des = d["ta_ps"] / 1000, d["tb_ps"] / 1000, d["desfase_b_ps"] / 1000
    ent = d["entradas"]
    t0, t1 = 2.5 * ta, 13 * ta
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    filas = []

    def reloj(nombre, periodo, primero, y):
        xs, ys = [], []
        t = primero - periodo
        while t < t1:
            xs += [t, t, t + periodo / 2, t + periodo / 2]
            ys += [0, 0.8, 0.8, 0]
            t += periodo
        xs = np.clip(xs, t0, t1)
        a.plot(xs, [y + v for v in ys], "k", lw=0.6)
        filas.append((nombre, y))

    def escalon(nombre, tiempos, valores, y):
        xs, ys = [t0], [valores[0]]
        for t, v in zip(tiempos, valores):
            xs += [t, t]
            ys += [ys[-1], v]
        xs.append(t1)
        ys.append(ys[-1])
        xs = np.clip(xs, t0, t1)
        a.plot(xs, [y + 0.8 * v for v in ys], "k", lw=0.9)
        filas.append((nombre, y))

    ta_ed = [k * ta for k in range(len(ent))]          # flancos de A (el banco cuenta desde el primero)
    # entradas: cambian justo después del flanco anterior y las registra el flanco k
    t_in = [max(t0, (k - 1) * ta + 0.3) for k in range(len(ent))]
    reloj("clk", ta, 0, 8.0)
    escalon("pulso_a", t_in, [e[2] for e in ent], 6.8)
    escalon("nivel_a", t_in, [e[1] for e in ent], 5.6)
    escalon("ocupado_a", [t + 0.3 for t in ta_ed], d["ocupado_a"], 4.4)
    reloj("clk_b", tb, des, 3.2)
    tb_ed = [x[4] / 1000 for x in d["b"]]
    escalon("nivel_b", [t + 0.3 for t in tb_ed], [x[0] for x in d["b"]], 2.0)
    escalon("pulso_b", [t + 0.3 for t in tb_ed], [x[1] for x in d["b"]], 0.8)
    escalon("valido_b", [t + 0.3 for t in tb_ed], [x[2] for x in d["b"]], -0.4)
    for nombre, y in filas:
        a.text(t0 - 1, y + 0.4, nombre, ha="right", va="center", fontsize=7)
    a.set_xlim(t0 - 12, t1)
    a.set_ylim(-0.7, 9.1)
    a.set_yticks([])
    for s in ("left", "right", "top"):
        a.spines[s].set_visible(False)
    a.set_xlabel("tiempo (ns) desde el primer flanco de clk")
    guardar(fig, "ondas-cdc")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
