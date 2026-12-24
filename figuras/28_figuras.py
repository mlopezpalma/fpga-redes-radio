"""Figuras grandes del capítulo 28: grafo de la FFT, arquitectura de 28a, SNR, saturación, espectro y ondas.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Los datos salen del modelo bit a bit de hdl/28a-fft
(calculos/cap28.py) y de la traza de la simulación (evidencia/trazas/28a-fft-arranque.json).
Salida: png/23-<nombre>.png.   Uso: python figuras/28_figuras.py [nombre ...]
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

import ondas  # noqa: E402
from calculos import cap28 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7, "lines.linewidth": 0.9})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.7"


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
    fig.savefig(PNG / f"28-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def registro(a, x, y, h):
    a.add_patch(plt.Rectangle((x, y), 0.16, h, fc="0.6", ec="k", lw=0.6))


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


def rev(n, S):
    return int(f"{n:0{S}b}"[::-1], 2)


# ---------------------------------------------------------------- grafo de flujo de la FFT DIF de 8 puntos
@figura
def flujo_dif():
    N, S = 8, 3
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    xs = [0, 2.2, 4.4, 6.6]
    for s in range(S):
        D = N >> (s + 1)
        for g in range(0, N, 2 * D):
            for j in range(D):
                p, q = g + j, g + j + D
                x0, x1 = xs[s] + 0.3, xs[s + 1] - 0.3
                a.plot([x0, x1], [-p, -p], "k", lw=0.6)
                a.plot([x0, x1], [-q, -p], "k", lw=0.6)
                a.plot([x0, x1], [-p, -q], color=G1, lw=0.6)
                a.plot([x0, x1], [-q, -q], color=G1, lw=0.6)
                a.text(x1 - 0.55, -q + 0.12, "−1", fontsize=7, color=G1)
                if j:
                    a.text(x1 + 0.02, -q + 0.12, f"$W_{{{2 * D}}}^{{{j}}}$", fontsize=7)
    for s in range(S + 1):
        for n in range(N):
            a.plot(xs[s], -n, "ko", ms=2.5)
            if s < S:
                a.plot([xs[s], xs[s] + 0.3], [-n, -n], "k", lw=0.6)
            if s > 0:
                a.plot([xs[s] - 0.3, xs[s]], [-n, -n], "k", lw=0.6)
    for n in range(N):
        a.text(xs[0] - 0.15, -n, f"x[{n}]", ha="right", va="center", fontsize=7)
        a.text(xs[-1] + 0.15, -n, f"X[{rev(n, S)}]", ha="left", va="center", fontsize=7)
    for s in range(S):
        a.text((xs[s] + xs[s + 1]) / 2, 0.75, f"etapa {s}: M = {N >> s}", ha="center", fontsize=7)
    a.text(3.3, -8.0, "negro: a + b; gris: (a − b), multiplicada por $W_M^k$; las salidas quedan en orden de bits invertido",
           ha="center", fontsize=7)
    a.set_xlim(-0.9, 7.6)
    a.set_ylim(-8.4, 1.1)
    a.axis("off")
    guardar(fig, "flujo-dif", comas=False)


# ---------------------------------------------------------------- arquitectura de 28a
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 2.5))
    a.set_xlim(0, 12.4)
    a.set_ylim(0, 4.7)
    a.axis("off")
    a.text(0.0, 2.2, "ent", va="center", fontsize=7)
    flecha(a, 0.45, 2.2, 0.65, 2.2)
    caja(a, 0.65, 1.6, 1.25, 1.2, "re ↔ im\nsi es\ninversa", fs=7)
    registro(a, 2.0, 1.6, 1.2)
    x = 2.55
    for et, d, w in (("0", "128", "× W₂₅₆ᵏ"), ("1", "64", "× W₁₂₈ᵏ"), ("…", "", ""), ("7", "1", "× 1")):
        flecha(a, x - 0.39, 2.2, x, 2.2)
        if et == "…":
            a.text(x + 0.3, 2.2, "…", ha="center", va="center", fontsize=9)
            x += 0.95
            continue
        caja(a, x, 1.7, 1.45, 1.0, "mariposa\n±, /2", fs=7)
        caja(a, x + 0.1, 3.2, 1.25, 0.8, f"retardo\n{d}", gris="0.9", fs=7)
        a.annotate("", (x + 0.45, 3.2), (x + 0.45, 2.7), arrowprops={"arrowstyle": "->", "lw": 0.6})
        a.annotate("", (x + 1.0, 2.7), (x + 1.0, 3.2), arrowprops={"arrowstyle": "->", "lw": 0.6})
        caja(a, x + 0.1, 0.55, 1.25, 0.75, w, fs=7, gris="white" if w == "× 1" else "0.9")
        a.annotate("", (x + 0.72, 1.3), (x + 0.72, 1.7), arrowprops={"arrowstyle": "->", "lw": 0.6})
        a.text(x + 0.72, 4.25, f"etapa {et}", ha="center", fontsize=7)
        registro(a, x + 1.45, 0.55, 0.75)
        a.plot([x + 1.61, x + 1.78, x + 1.78], [0.92, 0.92, 2.2], "k", lw=0.6)
        x += 2.17
    flecha(a, x - 0.39, 2.2, x, 2.2)
    caja(a, x, 1.5, 1.6, 1.4, "RAM de N:\nreordena", gris="0.9", fs=7)
    registro(a, x + 1.7, 1.5, 1.4)
    flecha(a, x + 1.86, 2.2, x + 2.1, 2.2)
    a.text(x + 2.12, 2.2, "sal", va="center", fontsize=7)
    a.text(6.2, 0.05, "gris claro: memoria o ROM; gris oscuro: registro; cada etapa: 3 ciclos y su retardo",
           ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


@figura
def etapa():
    fig, a = plt.subplots(figsize=(5.4, 2.8))
    a.set_xlim(0, 12.6)
    a.set_ylim(-0.25, 5.4)
    a.axis("off")
    a.text(0.0, 2.0, "x (b)", va="center", fontsize=7)
    flecha(a, 0.6, 2.0, 1.3, 2.0)
    caja(a, 1.3, 1.3, 1.6, 1.4, "d + x\nd − x\n/2 al par\nsatura", fs=7)
    caja(a, 1.3, 3.6, 1.6, 0.9, "retardo D\n(RAM)", gris="0.9", fs=7)
    caja(a, 3.4, 3.6, 0.9, 0.9, "mux\nl", fs=7)
    a.plot([0.9, 0.9, 3.4], [2.0, 4.3, 4.3], "k", lw=0.6)
    a.annotate("", (3.4, 4.3), (3.0, 4.3), arrowprops={"arrowstyle": "->", "lw": 0.6})
    a.plot([2.9, 3.2, 3.2, 3.4], [2.3, 2.3, 3.8, 3.8], "k", lw=0.6)
    a.plot([4.3, 4.6, 4.6, 0.95, 0.95], [4.05, 4.05, 5.0, 5.0, 4.5], "k", lw=0.6)
    a.annotate("", (1.3, 4.05), (0.95, 4.05), arrowprops={"arrowstyle": "->", "lw": 0.6})
    a.text(2.7, 5.1, "seg = 0: entra x; seg = 1: entra d − x", ha="center", fontsize=7)
    a.annotate("", (2.1, 2.7), (2.1, 3.6), arrowprops={"arrowstyle": "->", "lw": 0.6})
    a.text(2.18, 3.05, "d (a)", fontsize=7)
    caja(a, 3.4, 1.3, 0.9, 1.4, "mux\nu", fs=7)
    a.plot([2.9, 3.4], [1.7, 1.7], "k", lw=0.6)
    a.text(1.3, 0.45, "seg = 0: sale d\nseg = 1: sale d + x", fontsize=7)
    registro(a, 4.5, 1.3, 1.4)
    flecha(a, 4.3, 2.0, 4.5, 2.0)
    caja(a, 3.9, 0.0, 1.45, 0.8, "ROM de $W_M^k$\n(seg ? 0 : k)", gris="0.9", fs=7)
    registro(a, 5.45, 0.0, 0.8)
    caja(a, 5.9, 1.3, 1.5, 1.4, "4 productos\n16 × 18\n(4 DSP)", fs=7)
    flecha(a, 4.66, 2.0, 5.9, 2.0)
    a.plot([5.61, 6.65, 6.65], [0.4, 0.4, 1.3], "k", lw=0.6)
    registro(a, 7.55, 1.3, 1.4)
    flecha(a, 7.4, 2.0, 7.55, 2.0)
    caja(a, 8.0, 1.3, 1.7, 1.4, "pr = p1 − p2\npi = p3 + p4\nredondeo y\nsatura", fs=7)
    flecha(a, 7.71, 2.0, 8.0, 2.0)
    registro(a, 9.85, 1.3, 1.4)
    flecha(a, 9.7, 2.0, 9.85, 2.0)
    flecha(a, 10.01, 2.0, 10.6, 2.0)
    a.text(10.65, 2.0, "y", va="center", fontsize=7)
    for xx, t in ((4.58, "ciclo 1"), (7.63, "ciclo 2"), (9.93, "ciclo 3")):
        a.text(xx, 2.85, t, ha="center", fontsize=7)
    a.text(8.4, 4.3, "M ≤ 4 (dos últimas etapas): sin ROM ni\nDSP; −j es cambiar re por im y un signo",
           fontsize=7)
    guardar(fig, "etapa", comas=False)


# ---------------------------------------------------------------- SNR frente a N y a W
@figura
def snr():
    Ns = [16, 32, 64, 128, 256, 512, 1024]
    fig, a = plt.subplots(figsize=(5.0, 2.8))
    for W, m in ((12, "^"), (16, "o"), (20, "s")):
        s = [C.snr(n, W=W) for n in Ns]
        a.semilogx(Ns, s, m, ms=4, color="k", mfc="white" if W == 20 else "k", label=f"escalada, W = {W}")
        A = (1 << (W - 1)) - 1
        a.semilogx(Ns, [10 * math.log10((A ** 2 / 2 / n) / C.ruido_teorico(n)) for n in Ns], "k-", lw=0.6)
    s = [C.snr(n, previa=True) for n in Ns]
    a.semilogx(Ns, s, "D", ms=3.5, color=G1, label="entrada /N, sin escalar, W = 16")
    a.semilogx(Ns, [10 * math.log10((C.A16 ** 2 / 2 / n) / C.ruido_teorico(n, escala=False)) for n in Ns],
               "--", color=G1, lw=0.6)
    a.set_xscale("log", base=2)
    a.set_xlabel("puntos N")
    a.set_ylabel("SNR de la salida (dB)")
    a.legend(loc="lower left", fontsize=7)
    a.grid(True, color="0.9", lw=0.4)
    guardar(fig, "snr")


# ---------------------------------------------------------------- saturación frente a la amplitud de entrada
@figura
def saturacion():
    rng = np.random.default_rng(31)
    fig, a = plt.subplots(figsize=(5.0, 2.6))
    escalas = np.linspace(0.9, 1.4, 11)
    for N, m in ((64, "o"), (256, "s"), (1024, "^")):
        fr = []
        for e in escalas:
            dist = tot = 0
            for _ in range(max(4, 16384 // N)):
                Amax = e * 32767
                r = Amax * np.sqrt(rng.random(N))
                ang = 2 * np.pi * rng.random(N)
                xr = np.clip(np.floor(r * np.cos(ang)), -32768, 32767).astype(np.int64)
                xi = np.clip(np.floor(r * np.sin(ang)), -32768, 32767).astype(np.int64)
                p = C.FFT.fft(xr, xi, N=N)
                q = C.FFT.fft(xr, xi, N=N, W=24)
                dist += int(np.sum((p[0] != q[0]) | (p[1] != q[1])))
                tot += N
            fr.append(100 * dist / tot)
        a.plot(escalas, fr, m + "-", ms=3.5, color="k", mfc="white" if N == 1024 else "k", lw=0.7,
               label=f"N = {N}")
    a.axvline(1.0, color=G1, lw=0.6, ls="--")
    a.text(1.005, 30, "|x| = 2ᵂ⁻¹ − 1", fontsize=7)
    a.axvline(math.sqrt(2), color=G2, lw=0.6)
    a.text(1.27, 8, "√2: esquina\ndel cuadrado", fontsize=7)
    a.set_xlabel("módulo máximo de la entrada / (2ᵂ⁻¹ − 1)")
    a.set_ylabel("bins distintos del modelo sin límite (%)")
    a.legend(loc="upper left")
    guardar(fig, "saturacion")


# ---------------------------------------------------------------- espectrómetro
@figura
def espectro():
    N = 256
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.4), sharex=True)
    for ax, k0, tit in ((a, 20.0, "tono centrado en el bin 20"), (b, 20.5, "tono a medio bin: 20,5")):
        r = C.espectro_tono(N, k0=k0, A=30000, ventana=False)
        h = C.espectro_tono(N, k0=k0, A=30000, ventana=True)
        k = np.arange(N)
        ax.plot(k, r, "k-", lw=0.6, label="rectangular")
        ax.plot(k, h, "-", color=G1, lw=0.6, label="Hann")
        ax.set_ylim(-125, 5)
        ax.set_ylabel("dB (plena escala)")
        ax.set_title(tit, fontsize=7)
        ax.axhline(10 * math.log10(C.ruido(N)[1]) - 20 * math.log10(32768), color=G2, lw=0.5, ls="--")
    a.text(140, 10 * math.log10(C.ruido(N)[1]) - 20 * math.log10(32768) + 4,
           "ruido de redondeo con ruido blanco a la entrada", fontsize=7)
    a.legend(loc="upper right", fontsize=7)
    b.set_xlabel("bin k (N = 256, modelo bit a bit de 28a)")
    guardar(fig, "espectro")


# ---------------------------------------------------------------- diagrama de tiempos (traza real)
@figura
def ondas_fft():
    ondas.dibujar("28a-fft-arranque", PNG / "28-ondas-fft.png",
                  [("clk", "reloj"), ("ent_val", "bit"), ("sal_val", "bit"), ("sal_ini", "bit"),
                   ("sal_k", "analogica"), ("sal_re", "analogica")],
                  desde=138, hasta=176, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
