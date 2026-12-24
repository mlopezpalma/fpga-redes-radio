"""Figuras grandes del capítulo 17: el arnés del experimento, sus resultados y el diseño 17a-media-exp.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra de 7 pt. Datos de calculos/cap17.py (ia/resultados.json) y de
la traza de la simulación de 17a (evidencia/trazas/17a-media-exp-escalon.json).
Salida: png/17-<nombre>.png.   Uso: python figuras/17_figuras.py [nombre ...]
"""
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch, Rectangle  # noqa: E402
import numpy as np  # noqa: E402

from calculos import cap17 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.9})
PNG = Path(__file__).resolve().parent / "png"
FIGURAS = {}
G1, G2, G3 = "0.45", "0.7", "0.88"


def figura(f):
    FIGURAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, ejes=True):
    if ejes:
        for a in fig.axes:
            a.spines[["top", "right"]].set_visible(False)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"17-{nombre}.png", dpi=300, bbox_inches="tight", pad_inches=0.03)
    plt.close(fig)


def caja(ax, x, y, w, h, texto, gris="white", lw=0.8, ls="-"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08", fc=gris, ec="k",
                                lw=lw, ls=ls))
    ax.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=7, linespacing=1.25)


def flecha(ax, a, b, texto=None, desp=(0, 0.12), estilo="-|>", ls="-", rad=0.0):
    ax.add_patch(FancyArrowPatch(a, b, arrowstyle=estilo, mutation_scale=7, lw=0.7, color="k", ls=ls,
                                 connectionstyle=f"arc3,rad={rad}"))
    if texto:
        ax.text((a[0] + b[0]) / 2 + desp[0], (a[1] + b[1]) / 2 + desp[1], texto, ha="center", va="center",
                fontsize=7)


# ---------------------------------------------------------------- el arnés
@figura
def bucle():
    fig, ax = plt.subplots(figsize=(5.3, 2.6))
    ax.set_xlim(0, 10.6)
    ax.set_ylim(0.3, 5.2)
    ax.axis("off")
    caja(ax, 0.1, 3.6, 2.0, 1.2, "prompt\n+ adjuntos:\ntb/, modelo.py", G3)
    caja(ax, 2.9, 3.6, 2.0, 1.2, "modelo local\n(ollama, T y\nsemilla fijas)")
    caja(ax, 5.7, 3.6, 2.2, 1.2, "copia aislada:\nfpga.yaml y\nbanco del libro")
    caja(ax, 8.6, 3.6, 1.9, 1.2, "Icarus o GHDL\n+ yosys:\n¿sintetizable?")
    caja(ax, 8.6, 1.6, 1.9, 1.2, "banco cocotb\nbit a bit con\nmodelo.py")
    caja(ax, 5.7, 1.6, 2.2, 1.2, "volcado VCD\nde las salidas\nfrente al humano")
    caja(ax, 2.9, 1.6, 2.0, 1.2, "clasificador:\nsintaxis, reset,\nlatencia…")
    caja(ax, 0.1, 1.6, 2.0, 1.2, "síntesis ECP5\nrecursos frente\nal humano", G3)
    flecha(ax, (2.1, 4.2), (2.9, 4.2))
    flecha(ax, (4.9, 4.2), (5.7, 4.2))
    ax.text(5.3, 4.4, "código", ha="center", fontsize=7)
    flecha(ax, (7.9, 4.2), (8.6, 4.2))
    flecha(ax, (9.55, 3.6), (9.55, 2.8), "compila", desp=(0.5, 0))
    flecha(ax, (8.6, 2.2), (7.9, 2.2))
    ax.text(8.25, 2.95, "falla", ha="center", fontsize=7)
    flecha(ax, (5.7, 2.2), (4.9, 2.2))
    flecha(ax, (3.9, 2.8), (3.9, 3.6), "errores del compilador\ny del banco, hasta 3 veces", desp=(-1.45, 0), ls="--")
    for a, b in (((9.55, 1.6), (9.55, 0.9)), ((9.55, 0.9), (1.1, 0.9))):
        ax.add_patch(FancyArrowPatch(a, b, arrowstyle="-", lw=0.7, color="k"))
    ax.add_patch(FancyArrowPatch((1.1, 0.9), (1.1, 1.6), arrowstyle="-|>", mutation_scale=7, lw=0.7, color="k"))
    ax.text(5.3, 0.6, "pasa: fin de la ejecución (si no compila, el error va directo al modelo)", ha="center",
            fontsize=7)
    guardar(fig, "bucle", ejes=False)


# ---------------------------------------------------------------- resultados por prompt
@figura
def mapa():
    ids = sorted({e["id"] for e in C.EJEC}, key=lambda i: (int(i[:2]), i))
    cols = [(m, s) for m in C.MODELOS for s in C.RES["semillas"]]
    M = np.full((len(ids), len(cols)), np.nan)
    for e in C.EJEC:
        i, j = ids.index(e["id"]), cols.index((e["modelo"], e["semilla"]))
        # 0 no compila nunca, 1 compila y falla todo, 2 pasa alguna prueba, 3 pasa el banco
        M[i, j] = 3 if e["intento_pasa"] else 2 if any(p[0] for p in e.get("pruebas", [])) else \
            1 if any(e.get("compila", [])) else 0
    mitad = (len(ids) + 1) // 2
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 0.13 * mitad + 0.9))
    grises = {0: "white", 1: "0.8", 2: "0.5", 3: "0.1"}
    for ax, parte in zip(axs, (range(0, mitad), range(mitad, len(ids)))):
        parte = list(parte)
        for fila, i in enumerate(parte):
            for j in range(len(cols)):
                v = M[i, j]
                x = j + (0.4 if j >= len(C.RES["semillas"]) else 0)
                if np.isnan(v):
                    ax.add_patch(Rectangle((x, fila), 0.9, 0.85, fc="white", ec=G2, lw=0.3, hatch="////"))
                else:
                    ax.add_patch(Rectangle((x, fila), 0.9, 0.85, fc=grises[int(v)], ec="k", lw=0.3))
            ax.text(-0.3, fila + 0.42, ids[i], ha="right", va="center", fontsize=7)
        ax.set_xlim(-4.2, len(cols) + 0.5)
        ax.set_ylim(len(parte), -1.6)
        ax.axis("off")
        n = len(C.RES["semillas"])
        ax.text(n / 2 - 0.05, -0.9, "Qwen2.5 7B", ha="center", fontsize=7)
        ax.text(n + 0.4 + n / 2 - 0.05, -0.9, "Llama 3.1 8B", ha="center", fontsize=7)
    hs = [Rectangle((0, 0), 1, 1, fc=grises[k], ec="k", lw=0.3) for k in (3, 2, 1, 0)]
    hs.append(Rectangle((0, 0), 1, 1, fc="white", ec=G2, lw=0.3, hatch="////"))
    fig.legend(hs, ["pasa el banco", "pasa alguna prueba", "compila y falla", "no compila nunca", "sin hacer"],
               loc="lower center", ncol=5, fontsize=7, handlelength=1.2, columnspacing=1.0)
    fig.subplots_adjust(left=0.01, right=0.99, top=0.99, bottom=0.07, wspace=0.05)
    guardar(fig, "mapa", ejes=False)


@figura
def intentos():
    r = np.arange(1, C.R + 1)
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.2, 2.3))
    for m in C.MODELOS:
        ej = C.de(m)
        if not ej:
            continue
        n = len(ej)
        q = m.startswith("qwen")
        dx = -0.06 if q else 0.06
        for ax, x in ((a, [round(C.compila_hasta(ej, k) * n) for k in r]), (b, [C.acumulada(ej, k) for k in r])):
            ic = np.array([C.wilson(v, n) for v in x]) * 100
            med = np.array(x) / n * 100
            ax.errorbar(r + dx, med, yerr=[med - ic[:, 0], ic[:, 1] - med], fmt="o" if q else "s", ms=3.5,
                        color="k", mfc="k" if q else "white", capsize=2, lw=0.7, label=f"{C.NOMBRE[m]} (n = {n})")
        pc, qc = C.compila_hasta(ej, 1), C.q_compila(ej)[0]
        a.plot(r, C.independiente(pc, r) * 100, ls="--", color=G1, lw=0.7)
        a.plot(r, [C.reparacion(pc, qc, k) * 100 for k in r], ls=":", color="k", lw=0.8)
    a.plot([], [], ls="--", color=G1, label="independientes")
    a.plot([], [], ls=":", color="k", label="con q medido")
    for ax, et in ((a, "han compilado (%)"), (b, "pasan el banco (%)")):
        ax.set_xticks(r)
        ax.set_xlabel("intentos r")
        ax.set_ylabel(et)
        ax.set_ylim(0, 60)
    a.legend(loc="upper left", fontsize=7)
    b.legend(loc="upper left", fontsize=7)
    fig.tight_layout(w_pad=1.5)
    guardar(fig, "intentos")


@figura
def tipos():
    fig, ax = plt.subplots(figsize=(4.8, 2.3))
    grises = ["0.1", "0.3", "0.45", "0.6", "0.72", "0.84", "white"]
    filas = []
    for m in C.MODELOS:
        ej = C.de(m)
        if ej:
            filas += [(f"{C.NOMBRE[m]}\n1.er intento", C.tipos(ej, "tipo_1")),
                      (f"{C.NOMBRE[m]}\nal final", C.tipos(ej, "tipo_final"))]
    for i, (et, d) in enumerate(filas):
        tot = sum(d.values()) or 1
        x = 0
        for t, g in zip(C.TIPOS, grises):
            v = d[t] / tot * 100
            ax.barh(i, v, left=x, color=g, edgecolor="k", lw=0.4, label=t if i == 0 else None)
            if v >= 7:
                ax.text(x + v / 2, i, str(d[t]), ha="center", va="center", fontsize=7,
                        color="white" if g in ("0.1", "0.3", "0.45") else "k")
            x += v
    ax.set_yticks(range(len(filas)))
    ax.set_yticklabels([f for f, _ in filas], fontsize=7)
    ax.invert_yaxis()
    ax.set_xlabel("fallos de cada tipo (% de las ejecuciones que fallan; el número dentro)")
    ax.set_xlim(0, 100)
    ax.legend(loc="upper center", bbox_to_anchor=(0.45, -0.25), ncol=4, fontsize=7)
    guardar(fig, "tipos")


@figura
def passk_grande():
    fig, ax = plt.subplots(figsize=(4.6, 2.3))
    k = np.arange(1, 21)
    for p, ls in ((0.02, ":"), (0.1, "--"), (0.3, "-."), (0.6, "-")):
        ax.plot(k, (1 - (1 - p) ** k) * 100, ls=ls, color="k", marker=".", ms=3, label=f"p = {coma(p)}")
    for m in C.MODELOS:
        ej = C.de(m)
        if not ej:
            continue
        v = [C.pass_k_modelo(ej, kk) * 100 for kk in (1, 2, 3)]
        ax.plot([1, 2, 3], v, "o" if m.startswith("qwen") else "s", ms=4, color="k",
                mfc="k" if m.startswith("qwen") else "white", label=f"{C.NOMBRE[m]}, estimador sin sesgo")
    ax.axhline(100, color=G2, lw=0.5)
    ax.set_xlabel("k (muestras por prompt)")
    ax.set_ylabel("pass@k (%)")
    ax.set_xticks([1, 2, 3, 5, 10, 15, 20])
    ax.legend(loc="center right", fontsize=7)
    guardar(fig, "passk-grande")


@figura
def complejidad():
    lh = C.lineas_humano()
    fig, ax = plt.subplots(figsize=(4.6, 2.1))
    ids = sorted(lh)
    rng = np.random.default_rng(3)
    for i in ids:
        ej = [e for e in C.EJEC if e["id"] == i]
        if not ej or not lh[i]:
            continue
        frac = sum(any(e.get("compila", [])) for e in ej) / len(ej)
        ax.plot(lh[i] * rng.uniform(0.97, 1.03), frac * 100 + rng.uniform(-1.5, 1.5), "o", ms=3, color="k",
                mfc="k" if frac else "white")
    ax.set_xscale("log")
    ax.set_xlabel("líneas del RTL del libro que sustituye la IA (escala logarítmica)")
    ax.set_ylabel("compilan alguna vez (%)")
    ax.set_ylim(-5, 105)
    guardar(fig, "complejidad")


# ---------------------------------------------------------------- el diseño 17a
@figura
def arquitectura():
    fig, ax = plt.subplots(figsize=(5.2, 2.0))
    ax.set_xlim(0, 10.4)
    ax.set_ylim(-0.1, 3.8)
    ax.axis("off")
    caja(ax, 0.1, 1.9, 1.2, 0.8, "x · 2ᴳ\n(cables)")
    caja(ax, 1.8, 1.9, 1.7, 0.8, "restador\nW+G+1 bits")
    caja(ax, 4.0, 1.9, 1.2, 0.8, ">>> K\n(cables)")
    caja(ax, 5.8, 1.9, 1.4, 0.8, "sumador\nW+G bits")
    caja(ax, 7.6, 1.9, 1.0, 0.8, "acc\n(reg)", G3)
    caja(ax, 5.8, 0.3, 1.4, 0.8, "+ 2ᴳ⁻¹ y\n>>> G")
    caja(ax, 7.6, 0.3, 1.0, 0.8, "y\n(reg)", G3)
    caja(ax, 7.6, 2.95, 1.0, 0.7, "v1\n(reg)", G3)
    caja(ax, 9.1, 2.95, 1.2, 0.7, "y_val\n(reg)", G3)
    flecha(ax, (1.3, 2.3), (1.9, 2.3))
    flecha(ax, (3.4, 2.3), (4.0, 2.3))
    ax.text(3.7, 2.85, "dif", ha="center", fontsize=7)
    flecha(ax, (5.2, 2.3), (5.8, 2.3))
    flecha(ax, (7.2, 2.3), (7.6, 2.3))
    ax.text(8.1, 1.65, "habilita: x_val", ha="center", fontsize=7)
    for a, b in (((8.6, 2.3), (9.0, 2.3)), ((9.0, 2.3), (9.0, 1.4)), ((9.0, 1.4), (2.65, 1.4))):
        ax.add_patch(FancyArrowPatch(a, b, arrowstyle="-", lw=0.7))
    flecha(ax, (2.65, 1.4), (2.65, 1.9))
    flecha(ax, (6.5, 1.4), (6.5, 1.9))
    flecha(ax, (5.3, 1.4), (5.3, 0.7), estilo="-")
    flecha(ax, (5.3, 0.7), (5.8, 0.7))
    flecha(ax, (7.2, 0.7), (7.6, 0.7))
    flecha(ax, (8.6, 0.7), (9.4, 0.7))
    ax.text(9.6, 0.7, "y", va="center", fontsize=7)
    flecha(ax, (6.7, 3.3), (7.6, 3.3))
    ax.text(6.3, 3.3, "x_val", va="center", ha="center", fontsize=7)
    flecha(ax, (8.6, 3.3), (9.1, 3.3))
    ax.text(0.7, 3.1, "x (W bits, con signo)", ha="center", fontsize=7)
    flecha(ax, (0.7, 2.95), (0.7, 2.7))
    ax.text(6.5, 0.05, "acc de antes del flanco", ha="center", fontsize=7, color="0.3")
    guardar(fig, "arquitectura", ejes=False)


@figura
def ondas_ema():
    ondas.dibujar("17a-media-exp-escalon", str(PNG / "17-ondas-ema.png"),
                  [("clk", "reloj"), ("rst", "bit"), ("x_val", "bit"), ("x", "bus"), ("y", "analogica"),
                   ("y_val", "bit")], desde=0, hasta=56, formato="d")



@figura
def ondas_ia():
    """La traza humana y la del primer intento de Qwen2.5 7B (semilla 1) bajo el mismo banco, juntas."""
    import json
    T = ondas.TRAZAS
    h = json.loads((T / "17a-media-exp-escalon.json").read_text(encoding="utf-8"))["datos"]
    g = json.loads((T / "17a-ia-qwen2.5-7b-s1-k1.json").read_text(encoding="utf-8"))["datos"]
    n = 50
    fig, (a, b) = plt.subplots(2, 1, figsize=(4.7, 2.6), sharex=True, gridspec_kw={"height_ratios": [1, 1.6]})
    filas = [("x_val", h["x_val"]), ("y_val libro", h["y_val"]), ("y_val IA", g["y_val"])]
    for k, (nombre, v) in enumerate(reversed(filas)):
        base = 1.3 * k
        xs, ys = [], []
        for i, bit in enumerate(v[:n]):
            xs += [i, i + 1]
            ys += [base + 0.8 * (bit or 0)] * 2
        a.plot(xs, ys, color="k", lw=0.8)
        a.text(-0.8, base + 0.4, nombre, ha="right", va="center", fontsize=7)
    a.set_yticks([])
    a.spines[["left"]].set_visible(False)
    yl = [v if v is not None else 0 for v in h["y"][:n]]
    yg = [v if v is not None else 0 for v in g["y"][:n]]
    b.step(range(n), yl, where="post", color="k", lw=0.8, label="y del libro")
    b.step(range(n), yg, where="post", color=G1, ls="--", lw=0.8, label="y de la IA")
    b.set_xlabel("ciclo de reloj")
    b.set_ylabel("y")
    b.legend(loc="upper left", fontsize=7)
    b.set_xlim(-0.5, n)
    fig.subplots_adjust(left=0.18, hspace=0.12)
    guardar(fig, "ondas-ia")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or FIGURAS):
        FIGURAS[nombre.replace("-", "_")]()
        print("ok", nombre)
