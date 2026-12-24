"""Figuras grandes del capítulo 54: arquitectura del motor 54a, tabla de descriptores y mapas de memoria,
ciclos frente a la latencia (banco, modelo y fórmula), ocupación del motor ciclo a ciclo (modelo de tiempos,
idéntico al banco), memoria y tiempo al escalar la red, y los diagramas de tiempos de las trazas del banco
(evidencia/trazas/54a-motor-53a.json y 54a-motor-grande-l64.json).

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/53-<nombre>.png.
Uso: python figuras/54_figuras.py [nombre ...]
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

from calculos import cap54 as C  # noqa: E402
import ondas  # noqa: E402

M = C.MOD
plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
D52, DG = C.DIMS["53a"], C.DIMS["grande"]


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def potencia(v, _=None):
    if v >= 1e5:
        e = int(round(np.log10(v)))
        if abs(v - 10 ** e) < 1e-6 * v:
            return "10" + str(e).translate(str.maketrans("0123456789", "⁰¹²³⁴⁵⁶⁷⁸⁹"))
    return coma(v)


def guardar(fig, nombre, comas=True):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas:
                for eje, esc in ((a.xaxis, a.get_xscale()), (a.yaxis, a.get_yscale())):
                    eje.set_major_formatter(plt.FuncFormatter(coma if esc == "linear" else potencia))
                    if esc != "linear":
                        eje.set_minor_formatter(plt.NullFormatter())
    fig.tight_layout(pad=0.4)
    fig.savefig(PNG / f"54-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, dx=0.0, dy=0.12):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2 + dx, (y0 + y1) / 2 + dy, texto, ha="center", fontsize=7)


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 3.5))
    a.set_xlim(0, 13.4)
    a.set_ylim(0, 8.4)
    a.axis("off")
    # memoria externa y buscador
    caja(a, 0.1, 6.4, 2.4, 1.3, "memoria de pesos\n(BRAM o externa),\nlatencia L", gris="0.9", fs=7)
    caja(a, 3.4, 6.4, 2.3, 1.3, "buscador:\nrecorre los\ndescriptores")
    flecha(a, 3.4, 7.3, 2.5, 7.3)
    a.text(2.95, 7.85, "pide ráfaga", ha="center", fontsize=7)
    flecha(a, 2.5, 6.7, 3.0, 6.7)
    a.plot([3.0, 3.0], [6.7, 5.45], "k", lw=0.7)
    flecha(a, 3.0, 5.45, 3.4, 5.45)
    caja(a, 3.4, 4.9, 2.3, 1.1, f"FIFO de pesos\n{C.D} × {8 * C.P} bits", gris="0.9")
    a.text(1.5, 5.75, "ráfagas de\nT palabras", fontsize=7, ha="center")
    # descriptores y control
    caja(a, 6.7, 6.4, 2.5, 1.3, "tabla de\ndescriptores\n(una fila por capa)", gris="0.9")
    flecha(a, 6.7, 7.05, 5.7, 7.05)
    caja(a, 10.0, 6.4, 2.9, 1.3, "control: capa d,\npasada q, entrada i;\nespera si no hay peso", fs=7)
    flecha(a, 9.2, 7.05, 10.0, 7.05)
    a.annotate("", (7.95, 7.7), (7.95, 8.15), arrowprops={"arrowstyle": "->", "lw": 0.7})
    a.text(8.15, 8.0, "configuración", fontsize=7)
    # activaciones
    caja(a, 0.1, 2.9, 2.6, 1.6, "activaciones\n(BRAM, dos zonas)\nzona 0 | zona 1", gris="0.9")
    a.text(1.4, 4.75, "entrada", ha="center", fontsize=7)
    a.annotate("", (1.4, 4.5), (1.4, 4.65), arrowprops={"arrowstyle": "->", "lw": 0.7})
    # MAC
    ys = (4.3, 3.5, 2.7, 1.5)
    for k, y in enumerate(ys):
        caja(a, 6.6, y, 0.9, 0.55, "×", fs=8)
        caja(a, 7.9, y, 0.9, 0.55, "+", fs=8)
        flecha(a, 7.5, y + 0.27, 7.9, y + 0.27)
        flecha(a, 5.0, y + 0.12, 6.6, y + 0.12)
        flecha(a, 5.55, y + 0.42, 6.6, y + 0.42)
        a.text(6.5, y + 0.62, "P − 1" if k == 3 else str(k), ha="right", va="bottom", fontsize=7)
    a.text(7.05, 2.25, "⋮", fontsize=10, ha="center")
    a.plot([4.55, 4.55, 5.55, 5.55], [4.9, 4.75, 4.75, ys[-1] + 0.42], "k", lw=0.6)
    a.text(4.45, 4.62, "P pesos", fontsize=7, ha="right")
    a.plot([2.7, 5.0, 5.0], [3.75, 3.75, ys[-1] + 0.12], "k", lw=0.6)
    a.text(3.8, 3.9, "x[i] a las P MAC", fontsize=7, ha="center")
    caja(a, 9.1, 3.6, 1.2, 1.25, "sesgos\nP × 64", gris="0.9", fs=7)
    a.annotate("", (8.8, 4.55), (9.1, 4.55), arrowprops={"arrowstyle": "->", "lw": 0.6})
    caja(a, 10.6, 2.4, 2.5, 1.8, "ReLU, ≫ S\ny saturación\n→ zona de salida\n\no logits → argmax", fs=7)
    flecha(a, 8.8, 3.0, 10.6, 3.0)
    a.plot([11.3, 11.3, 1.4, 1.4], [2.4, 0.95, 0.95, 2.9], "k", lw=0.6)
    a.annotate("", (1.4, 2.9), (1.4, 2.6), arrowprops={"arrowstyle": "->", "lw": 0.6})
    a.annotate("", (12.4, 1.6), (12.4, 2.4), arrowprops={"arrowstyle": "->", "lw": 0.6})
    a.text(12.4, 1.3, "clase, punt", ha="center", fontsize=7)
    a.text(6.2, 0.55, "las P salidas de cada pasada vuelven a la otra zona (doble búfer)",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- descriptores y mapas
@figura
def descriptores():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.4, 3.3), gridspec_kw={"height_ratios": [1.3, 1]})
    a.axis("off")
    cab = ["red", "d", "pesos w", "N", "M", "x", "y", "sesgos b", "S", "últ.", "K"]
    filas = []
    for nom, capas in (("53a", C.REDES.red_53a()), ("grande", C.REDES.red_grande())):
        prog = M.compila(capas)
        for l in range(len(capas)):
            w0, nm, campos, kk = prog["desc"][4 * l:4 * l + 4]
            filas.append([nom if l == 0 else "", str(l), coma(w0), str(nm & 0xFFFF), str(nm >> 16),
                          str(campos & 0xFF), str((campos >> 8) & 0xFF), str((campos >> 16) & 0xFF),
                          str((campos >> 24) & 0x1F), "sí" if campos >> 31 else "no",
                          coma(kk & 0xFFFFFF)])
    t = a.table(cellText=filas, colLabels=cab, loc="center", cellLoc="center")
    t.auto_set_font_size(False)
    t.set_fontsize(7)
    t.scale(1, 1.25)
    for (r, c), cel in t.get_celld().items():
        cel.set_linewidth(0.4)
        if r == 0:
            cel.set_facecolor("0.85")
    b.set_xlim(0, 1)
    b.set_ylim(0, 2.2)
    b.axis("off")
    K = [M.pasadas(m) * n for n, m in DG]
    x0 = 0.0
    tot = sum(K)
    for l, k in enumerate(K):
        w = max(k / tot, 0.03)
        b.add_patch(plt.Rectangle((x0, 1.25), w * 0.98, 0.55, fc=("0.9", "0.7", "0.5")[l], ec="k", lw=0.5))
        if w > 0.1:
            b.text(x0 + w / 2, 1.52, f"capa {l + 1}: {coma(k)}", ha="center", va="center", fontsize=7)
        x0 += w
    b.text(0.0, 1.95, "memoria de pesos de la red grande (palabras de 64 bits, seguidas; la capa 3 ocupa 256)", fontsize=7)
    for z, (txt, gris) in enumerate((("zona 0: palabras 0–127 (1024 bytes)", "0.9"),
                                     ("zona 1: palabras 128–255", "0.7"))):
        b.add_patch(plt.Rectangle((0.5 * z, 0.15), 0.49, 0.5, fc=gris, ec="k", lw=0.5))
        b.text(0.5 * z + 0.245, 0.4, txt, ha="center", va="center", fontsize=7)
    b.text(0.0, 0.8, "activaciones: capa 1 lee la zona 0 y escribe la 1; capa 2, al revés; y así",
           fontsize=7)
    guardar(fig, "descriptores", comas=False)


# ---------------------------------------------------------------- ciclos frente a la latencia
@figura
def latencia():
    fig, axs = plt.subplots(1, 2, figsize=(5.4, 2.4))
    ev = C.medidas()
    Ls = np.unique(np.round(np.logspace(0, np.log10(300), 60)).astype(int))
    for a, dims, nom, claves in ((axs[0], D52, "784-32-10", (("latencias_53a", C.D, "s"), ("sin_precarga", C.T, "o"))),
                                 (axs[1], DG, "784-256-128-10", (("latencias_grande", C.D, "s"),))):
        for dd, est in ((C.T, ":"), (C.D, "-"), (4 * C.D, "--")):
            a.plot(Ls, [M.ciclos_formula(dims, L, 1, fifo=dd) for L in Ls], "k" + est, label=f"fórmula, D = {dd}")
        for clave, dd, mk in claves:
            pts = [(f["latencia"], f["ciclos"]) for f in ev.get(clave, []) if f["cada"] == 1]
            a.plot(*zip(*pts), "k" + mk, ms=3.5, mfc="white", ls="none", label=f"banco, D = {dd}")
        a.axhline(M.ciclos_calculo(dims), color=G2, lw=0.6)
        a.set_xscale("log")
        a.set_yscale("log")
        a.set_xlabel("latencia L (ciclos)")
        a.set_title(nom, fontsize=7.5)
    axs[0].set_ylabel("ciclos por imagen")
    axs[0].legend(loc="upper left", fontsize=7)
    guardar(fig, "latencia")


# ---------------------------------------------------------------- ocupación ciclo a ciclo
@figura
def ocupacion():
    fig, axs = plt.subplots(3, 1, figsize=(5.4, 2.9), sharex=True)
    for a, L in zip(axs, (1, 64, 256)):
        reg = []
        M.ciclos(D52, L, registro=reg)
        e = np.array([r[2] for r in reg], float)
        ll = np.array([r[3] for r in reg], float)
        calc = np.array([r[0] == "CALC" for r in reg])
        n = len(reg)
        ventana = 40
        k = np.ones(ventana) / ventana
        a.fill_between(np.arange(n), 0, np.convolve(e, k, "same"), color=G2, lw=0, label="MAC trabajando")
        a.plot(np.arange(n), np.convolve(ll, k, "same"), "k", lw=0.6, label="palabras que llegan")
        a.plot(np.arange(n), np.where(calc, -0.12, np.nan), "k", lw=2, label="estado de cálculo")
        a.set_ylim(-0.25, 1.15)
        a.set_yticks([0, 1])
        a.text(1.0, 1.02, f"L = {L}", transform=a.transAxes, ha="right", va="bottom", fontsize=7)
    axs[0].legend(loc="upper center", ncol=3, fontsize=7, bbox_to_anchor=(0.45, 1.5))
    axs[-1].set_xlabel("ciclo desde la primera palabra de la imagen (red 784-32-10, D = 64)")
    axs[1].set_ylabel("fracción (media de 40 ciclos)")
    guardar(fig, "ocupacion")


# ---------------------------------------------------------------- memoria y tiempo al escalar
@figura
def escala():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    hs = 2 ** np.arange(4, 11)
    fam = [[(784, h), (h, h // 2), (h // 2, 10)] for h in hs]
    w = [C.pesos(f) for f in fam]
    a.plot(w, [C.bits_cableada(f) / 1024 for f in fam], "ko-", ms=3, mfc="white", label="cableada")
    a.plot(w, [sum(C.bits_motor().values()) / 1024] * len(w), "ks--", ms=3, mfc="white", label="motor")
    a.axhline(C.CHIPS["ecp5"][1] / 1024, color=G1, lw=0.6, ls=":")
    a.text(w[0], C.CHIPS["ecp5"][1] / 1024 * 1.2, "ECP5 25K", fontsize=7, color="0.3")
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("pesos de la red 784-h-h/2-10")
    a.set_ylabel("kbit dentro del chip")
    a.legend(loc="center right")
    for L, est, mk in ((1, "-", "o"), (64, "--", "s"), (256, ":", "^")):
        b.plot(w, [M.ciclos_formula(f, L) / C.F_REF * 1e3 for f in fam], "k" + est, marker=mk, ms=3,
               mfc="white", label=f"motor, L = {L}")
    b.set_xscale("log")
    b.set_yscale("log")
    b.set_xlabel("pesos de la red 784-h-h/2-10")
    b.set_ylabel("ms por imagen a 100 MHz")
    b.legend(loc="lower right")
    guardar(fig, "escala")


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_inicio():
    ondas.dibujar("54a-motor-53a", PNG / "54-ondas-inicio.png",
                  [("clk", "reloj"), ("listo", "bit"), ("ent_val", "bit"), ("mem_pide", "bit"),
                   ("mem_dir", "bus"), ("mem_val", "bit"), ("reservado", "analogica")],
                  desde=2, hasta=40, ancho_in=5.2, formato="d")


@figura
def ondas_capa():
    ondas.dibujar("54a-motor-grande-l64", PNG / "54-ondas-capa.png",
                  [("clk", "reloj"), ("est", "bus"), ("d", "bus"), ("espera", "bit"), ("fin", "bit"),
                   ("mem_pide", "bit"), ("mem_val", "bit"), ("reservado", "analogica")],
                  desde=22, hasta=72, ancho_in=5.2, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
