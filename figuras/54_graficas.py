"""Gráficas pequeñas del capítulo 54: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap54.py (modelo de hdl/54a-motor-red y evidencia del banco, evidencia/54-ciclos.json).
Salida: png/54-g-<nombre>.png.   Uso: python figuras/54_graficas.py [nombre ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap54 as C  # noqa: E402

M = C.MOD
plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
D52, DG = C.DIMS["53a"], C.DIMS["grande"]


def grafica(f):
    GRAFICAS[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def panel(n=2, **kw):
    return plt.subplots(1, n, figsize=(4.6, 1.8), **kw)


def potencia(v, _=None):
    if v >= 1e5:
        e = int(round(np.log10(v)))
        if abs(v - 10 ** e) < 1e-6 * v:
            return "10" + str(e).translate(str.maketrans("0123456789", "⁰¹²³⁴⁵⁶⁷⁸⁹"))
    return coma(v)


def guardar(fig, nombre, categorias=()):
    for a in fig.axes:
        a.spines[["top", "right"]].set_visible(False)
        for eje, esc in ((a.xaxis, a.get_xscale()), (a.yaxis, a.get_yscale())):
            if eje in categorias:
                continue
            if esc == "linear":
                eje.set_major_formatter(plt.FuncFormatter(coma))
            else:
                eje.set_major_formatter(plt.FuncFormatter(potencia))
                eje.set_minor_formatter(plt.NullFormatter())
    fig.tight_layout(pad=0.3, w_pad=1.5)
    PNG.mkdir(exist_ok=True)
    fig.savefig(PNG / f"54-g-{nombre}.png", dpi=300)
    plt.close(fig)


def medidas(clave):
    return C.medidas().get(clave, [])


def familia(h):
    """Redes 784-h-h/2-10: la escala del capítulo."""
    return [(784, h), (h, h // 2), (h // 2, 10)]


# ---------------------------------------------------------------- 1. la capa como dato
@grafica
def capa():
    fig, axs = panel()
    for a, (nom, dims) in zip(axs, (("784-32-10", D52), ("784-256-128-10", DG))):
        K = [M.pasadas(m) * n for n, m in dims]
        x = np.arange(len(K))
        a.bar(x, K, color=G2, ec="k", lw=0.5, width=0.6)
        for xi, k in zip(x, K):
            a.text(xi, k * 1.25, coma(k), ha="center", fontsize=7)
        a.set_yscale("log")
        a.set_ylim(10, max(K) * 6)
        a.set_xticks(x, [f"capa {l + 1}\n{n}→{m}" for l, (n, m) in enumerate(dims)])
        a.set_title(nom, fontsize=7)
    axs[0].set_ylabel("palabras de pesos $K_l$")
    guardar(fig, "capa", categorias=[a.xaxis for a in axs])


# ---------------------------------------------------------------- 2. generador de direcciones
@grafica
def direcciones():
    fig, (a, b) = panel()
    K = [M.pasadas(m) * n for n, m in D52]
    t = np.arange(sum(K))
    a.plot(t, t, "k")
    a.axvline(K[0], ls="--", color=G1, lw=0.6)
    a.text(K[0] * 0.5, sum(K) * 0.8, "capa 1", ha="center")
    a.text(K[0] + 60, sum(K) * 0.15, "capa 2", ha="left")
    a.set_xlabel("término t = qN + i")
    a.set_ylabel("dirección de pesos $a_w$")
    n = 784
    tt = np.arange(3 * n)
    b.plot(tt, (tt % n) // M.P, "k", lw=0.7)
    for q in range(1, 3):
        b.axvline(q * n, ls=":", color=G1, lw=0.6)
    b.set_xlabel("término t (3 pasadas, capa 1)")
    b.set_ylabel("palabra de entrada $a_x$")
    guardar(fig, "direcciones")


# ---------------------------------------------------------------- 3. ciclos
@grafica
def ciclos():
    fig, (a, b) = panel()
    ps = [1, 2, 4, 8, 16, 32]
    for dims, mk, nom in ((D52, "o", "784-32-10"), (DG, "s", "784-256-128-10")):
        a.plot(ps, [M.ciclos_calculo(dims, p) for p in ps], "k-" if mk == "o" else "k--", marker=mk,
               ms=3, mfc="white", label=nom)
    a.plot([8], [C.medidas()["red_53a"]["ciclos"]], "k*", ms=6)
    a.plot([8], [C.medidas()["red_grande"]["ciclos"]], "k*", ms=6, label="banco, P = 8")
    a.set_xscale("log", base=2)
    a.set_yscale("log")
    a.set_xlabel("MAC por ciclo P")
    a.set_ylabel("ciclos $C_{calc}$")
    a.set_ylim(150, 6e5)
    a.legend(loc="lower left", fontsize=7)
    for dims, est, nom in ((D52, "k-", "784-32-10"), (DG, "k--", "784-256-128-10")):
        fr = [100 * (M.ciclos_calculo(dims, p) - M.palabras(dims, p)) / M.ciclos_calculo(dims, p) for p in ps]
        b.plot(ps, fr, est, marker="o" if est == "k-" else "s", ms=3, mfc="white", label=nom)
    b.set_xscale("log", base=2)
    b.set_xlabel("MAC por ciclo P")
    b.set_ylabel("ciclos fijos (% de C)")
    b.set_ylim(0, 4)
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "ciclos")


# ---------------------------------------------------------------- 4. eficiencia
@grafica
def eficiencia():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ps = 2 ** np.arange(0, 7)
    for dims, est, mk, nom in ((D52, "k-", "o", "784-32-10"), (DG, "k--", "s", "784-256-128-10"),
                               ([(784, 10)], "k:", "^", "784-10 (una capa)")):
        a.plot(ps, [C.eficiencia(dims, p) for p in ps], est, marker=mk, ms=3, mfc="white", label=nom)
    a.set_xscale("log", base=2)
    a.set_xlabel("MAC por ciclo P (potencias de dos)")
    a.set_ylabel("η")
    a.set_ylim(0, 1.05)
    a.legend(loc="lower left")
    guardar(fig, "eficiencia")


# ---------------------------------------------------------------- 5. el techo de la memoria
@grafica
def techo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    ps = 2.0 ** np.arange(0, 7)
    W = C.pesos(DG)
    for bm, est in ((200, ":"), (400, "-."), (800, "--"), (1600, "-")):
        t = [max(W / (p * C.F_REF), W / (bm * 1e6)) * 1e3 for p in ps]
        a.plot(ps, t, "k" + est, label=f"{bm} MB/s")
        a.plot([bm / 100], [W / (bm * 1e6) * 1e3], "k|", ms=6)
    for cada, bm in ((1, 800), (2, 400), (4, 200)):
        ci = next(f["ciclos"] for f in medidas("latencias_grande") if f["latencia"] == 1 and f["cada"] == cada)
        a.plot([8], [ci / C.F_REF * 1e3], "ks", ms=3.5, mfc="white")
    a.set_xscale("log", base=2)
    a.set_yscale("log")
    a.set_xlabel("MAC por ciclo P (f = 100 MHz, pesos de 8 bits)")
    a.set_ylabel("ms por imagen")
    a.set_yticks([0.2, 0.5, 1, 2])
    a.legend(loc="upper right", ncol=2)
    guardar(fig, "techo")


# ---------------------------------------------------------------- 6. una ráfaga sin precarga
@grafica
def rafaga():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    Ts = np.arange(1, 129)
    for L, est in ((8, "-"), (32, "--"), (128, ":")):
        a.plot(Ts, [M.lam(L, 1, t, t) for t in Ts], "k" + est, label=f"L = {L}")
    for f in medidas("sin_precarga"):
        if f["latencia"] in (8, 32, 128):
            a.plot([16], [C.lam_medida(D52, f["ciclos"])], "ko", ms=3.5, mfc="white")
    a.plot([], [], "ko", ms=3.5, mfc="white", label="banco, T = 16")
    a.set_xscale("log", base=2)
    a.set_xlabel("longitud de ráfaga T (FIFO de una ráfaga, D = T)")
    a.set_ylabel("$\\lambda_1$ (palabras/ciclo)")
    a.set_ylim(0, 1.05)
    a.legend(loc="upper left")
    guardar(fig, "rafaga")


# ---------------------------------------------------------------- 7. la ventana de crédito
@grafica
def ventana():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    Ls = np.arange(1, 300)
    for dd, est in ((16, ":"), (32, "-."), (64, "-"), (128, "--")):
        a.plot(Ls, [M.lam(L, 1, dd) for L in Ls], "k" + est, label=f"D = {dd}")
    for clave, dd, mk in (("latencias_53a", 64, "s"), ("sin_precarga", 16, "o")):
        pts = [(f["latencia"], C.lam_medida(D52, f["ciclos"])) for f in medidas(clave) if f["cada"] == 1]
        a.plot(*zip(*pts), "k" + mk, ms=3.5, mfc="white", ls="none")
    a.set_xscale("log")
    a.set_xlabel("latencia de la memoria L (ciclos)")
    a.set_ylabel("λ (palabras/ciclo)")
    a.set_ylim(0, 1.08)
    a.legend(loc="lower left", ncol=2)
    guardar(fig, "ventana")


# ---------------------------------------------------------------- 8. la FIFO necesaria
@grafica
def fifo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    Ls = np.arange(1, 400)
    for t, est in ((8, ":"), (16, "-"), (32, "--")):
        a.plot(Ls, [C.fifo_necesaria(L, 1, t) for L in Ls], "k" + est, label=f"T = {t}")
    a.axhline(64, color=G1, lw=0.6)
    a.text(1.2, 70, "D = 64 (54a)", fontsize=7, color="0.3")
    a.axhline(512, color=G1, lw=0.6)
    a.text(1.2, 560, "512 palabras: 2 EBR a 64 bits", fontsize=7, color="0.3")
    a.plot([C.D - C.T - 2], [64], "kv", ms=4)
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_ylim(10, 1500)
    a.set_xlabel("latencia L (ciclos), β = 1")
    a.set_ylabel("D mínima (palabras)")
    a.legend(loc="lower right")
    guardar(fig, "fifo")


# ---------------------------------------------------------------- 9. ciclos con memoria: fórmula y banco
@grafica
def ciclos_memoria():
    fig, (a, b) = panel()
    for clave, dims, mk in (("latencias_53a", D52, "o"), ("latencias_grande", DG, "s"),
                            ("sin_precarga", D52, "^")):
        dd = C.T if clave == "sin_precarga" else C.D
        m = [(f["ciclos"], M.ciclos_formula(dims, f["latencia"], f["cada"], fifo=dd)) for f in medidas(clave)]
        a.plot(*zip(*m), "k" + mk, ms=3, mfc="white", ls="none")
        b.plot([f["latencia"] for f in medidas(clave)], [100 * (fo / me - 1) for me, fo in m],
               "k" + mk, ms=3, mfc="white", ls="none")
    v = np.array([2e3, 2e5])
    a.plot(v, v, color=G1, lw=0.6)
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("ciclos medidos en el banco")
    a.set_ylabel("ciclos de la fórmula")
    b.axhline(0, color=G1, lw=0.6)
    b.set_xscale("log")
    b.set_xlabel("latencia L")
    b.set_ylabel("error de la fórmula (%)")
    b.set_ylim(-2, 2)
    guardar(fig, "ciclos-memoria")


# ---------------------------------------------------------------- 10. búferes de activaciones
@grafica
def buferes():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    hs = np.arange(16, 1025, 16)
    fija = [2 * 8 * C.P * M.pasadas(max(max(n, m) for n, m in familia(h))) / 1024 for h in hs]
    justa = [8 * C.P * max(M.pasadas(n) + M.pasadas(m) for n, m in familia(h)) / 1024 for h in hs]
    a.plot(hs, fija, "k-", label="dos zonas fijas")
    a.plot(hs, justa, "k--", label="mínimo, capa a capa")
    a.axhline(C.bits_motor()["act"] / 1024, color=G1, lw=0.6)
    a.text(30, C.bits_motor()["act"] / 1024 - 1.2, "54a: 256 × 64 bits", fontsize=7, color="0.3")
    a.set_xlabel("neuronas de la primera capa oculta h (red 784-h-h/2-10)")
    a.set_ylabel("kbit de activaciones")
    a.legend(loc="lower right")
    guardar(fig, "buferes")


# ---------------------------------------------------------------- 11. memoria dentro del chip
@grafica
def area():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    hs = np.arange(16, 1025, 16)
    w = [C.pesos(familia(h)) for h in hs]
    a.plot(w, [C.bits_cableada(familia(h)) / 1024 for h in hs], "k-", label="cableada (pesos dentro)")
    a.plot(w, [sum(C.bits_motor().values()) / 1024] * len(hs), "k--", label="motor")
    for chip, (nom, bits) in C.CHIPS.items():
        a.axhline(bits / 1024, color=G1, lw=0.5, ls=":")
        a.text(2.2e5 if chip != "gowin" else 2.2e4, bits / 1024 * (1.12 if chip != "gowin" else 0.7),
               nom, fontsize=7, color="0.3")
    a.plot([C.pesos(D52), C.pesos(DG)], [C.bits_cableada(D52) / 1024, C.bits_cableada(DG) / 1024], "ko",
           ms=3.5, mfc="white")
    a.set_xscale("log")
    a.set_yscale("log")
    a.set_xlabel("pesos de la red")
    a.set_ylabel("kbit dentro del chip")
    a.legend(loc="upper left")
    guardar(fig, "area")


# ---------------------------------------------------------------- 12. tiempo al escalar
@grafica
def escala():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    Ls = np.arange(1, 300)
    cab = M.ciclos_calculo(DG) - M.C_DESC * (len(DG) - 1)
    for dd, est in ((16, ":"), (64, "-"), (256, "--")):
        a.plot(Ls, [M.ciclos_formula(DG, L, fifo=dd) / cab for L in Ls], "k" + est, label=f"D = {dd}")
    pts = [(f["latencia"], f["ciclos"] / cab) for f in medidas("latencias_grande") if f["cada"] == 1]
    a.plot(*zip(*pts), "ks", ms=3.5, mfc="white", ls="none", label="banco, D = 64")
    a.set_xscale("log")
    a.set_xlabel("latencia de la memoria L (ciclos), red 784-256-128-10")
    a.set_ylabel("$t_{motor}/t_{cab}$")
    a.set_ylim(0.9, 4.5)
    a.legend(loc="upper left")
    guardar(fig, "escala")


# ---------------------------------------------------------------- 13. cuándo compensa
@grafica
def compensa():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    R = np.arange(1, 11)
    a.plot(R, R * C.bits_cableada(D52) / 1024, "ko-", ms=3, mfc="white", label="R redes cableadas")
    a.plot(R, [sum(C.bits_motor().values()) / 1024] * len(R), "k--", label="un motor")
    a.axhline(C.CHIPS["ecp5"][1] / 1024, color=G1, lw=0.6, ls=":")
    a.text(1.1, C.CHIPS["ecp5"][1] / 1024 * 1.12, "ECP5 25K", fontsize=7, color="0.3")
    a.set_yscale("log")
    a.set_xlabel("redes del tamaño de 53a en el mismo chip, R")
    a.set_ylabel("kbit dentro del chip")
    a.set_ylim(20, 4000)
    a.legend(loc="center right")
    guardar(fig, "compensa")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
