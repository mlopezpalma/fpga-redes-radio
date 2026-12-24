"""Gráficas pequeñas del capítulo 26: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen del
modelo de hdl/26a-fir y de SciPy, a través de calculos/cap26.py. Salida: png/26-g-<nombre>.png.
Uso: python figuras/26_graficas.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from scipy import signal  # noqa: E402

from calculos import cap26 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
HF = C.remez(C.FIR.N)            # diseño en coma flotante
N, M = C.FIR.N, (C.FIR.N - 1) // 2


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
    fig.savefig(PNG / f"26-g-{nombre}.png", dpi=300)
    plt.close(fig)


def db(Hf):
    return 20 * np.log10(np.maximum(np.abs(Hf), 1e-9))


def tallos(a, x, y, color="k", ms=2.2):
    a.vlines(x, 0, y, color=color, lw=0.6)
    a.plot(x, y, "o", ms=ms, color=color)
    a.axhline(0, color=G2, lw=0.5)


# ---------------------------------------------------------------- convolución
@grafica
def convolucion():
    fig, (a, b) = panel()
    tallos(a, np.arange(N), C.H)
    a.set_xlabel("k")
    a.set_ylabel("$h_k$")
    xs = [0] * 5 + [16384] * 60
    ys = np.array(C.FIR.fir(xs)) / 16384
    n = np.arange(len(xs))
    b.step(n, np.array(xs) / 16384, where="post", color=G1, ls=":", label="x[n]")
    b.step(n, ys, where="post", color="k", label="y[n]")
    b.axvspan(5, 5 + N - 1, color="0.92")
    b.text(5 + (N - 1) / 2, 0.45, f"N − 1 = {N - 1}\nmuestras", ha="center")
    b.set_xlabel("n")
    b.legend(loc="lower right")
    guardar(fig, "convolucion")


# ---------------------------------------------------------------- respuesta
@grafica
def respuesta():
    fig, (a, b) = panel()
    w, Hf = C.respuesta(HF)
    a.plot(w, db(Hf), color=G1, lw=0.7, label="coma flotante")
    w, Hq = C.respuesta(C.H)
    a.plot(w, db(Hq), color="k", lw=0.6, label="26a, Q1.17")
    a.set_ylim(-110, 5)
    a.set_xlabel("f / fs")
    a.set_ylabel("|H| (dB)")
    a.legend(loc="upper right", fontsize=7)
    n = np.arange(160)
    for f, est, et in ((0.05, "k", "f = 0,05·fs"), (0.3, G1, "f = 0,3·fs")):
        xs = [round(30000 * math.sin(2 * math.pi * f * k)) for k in n]
        b.plot(n, np.array(C.FIR.fir(xs)) / 30000, color=est, lw=0.7, label=et)
    b.set_xlabel("n")
    b.set_ylabel("y / amplitud de x")
    b.set_ylim(-1.1, 1.7)
    b.legend(loc="upper center", ncol=2, fontsize=7)
    guardar(fig, "respuesta")


# ---------------------------------------------------------------- fase lineal
@grafica
def fase_lineal():
    fig, (a, b) = panel()
    w = np.linspace(0, 0.5, 4000)
    k = np.arange(N) - M
    A = np.cos(2 * np.pi * np.outer(w, k)) @ HF
    a.plot(w, A, color="k", label="A(ω), con signo")
    a.plot(w, np.abs(A), color=G1, ls=":", label="|H|")
    a.set_xlabel("f / fs")
    a.legend(loc="upper right")
    s = w >= 0.2
    b.plot(w[s], A[s] * 1e4, color="k")
    b.plot(w[s], np.abs(A[s]) * 1e4, color=G1, ls=":")
    b.axhline(0, color=G2, lw=0.5)
    b.set_xlabel("f / fs (banda eliminada)")
    b.set_ylabel("× 10⁻⁴")
    guardar(fig, "fase-lineal")


# ---------------------------------------------------------------- retardo de grupo
@grafica
def retardo():
    fig, (a, b) = panel()
    hm = signal.minimum_phase(HF, method="homomorphic", n_fft=1 << 14)
    for h, est, et in ((HF, "k", "simétrico"), (hm, G1, "fase mínima")):
        w, Hf = signal.freqz(h, worN=4000, fs=1)
        s = w <= 0.1
        a.plot(w[s], np.unwrap(np.angle(Hf))[s], color=est, label=et)
        w, gd = signal.group_delay((h, [1]), w=4000, fs=1)
        b.plot(w[s], gd[s], color=est, label=et)
    w0 = 0.05
    w, Hm = signal.freqz(hm, worN=4000, fs=1)
    fi = np.unwrap(np.angle(Hm))
    i = np.argmin(abs(w - w0))
    pend = (fi[i + 1] - fi[i - 1]) / (w[i + 1] - w[i - 1])
    t = np.linspace(0.02, 0.08, 10)
    a.plot(t, fi[i] + pend * (t - w0), color="k", ls="--", lw=0.6)
    a.plot([w0], [fi[i]], "o", ms=3, color="k")
    a.set_xlabel("f / fs")
    a.set_ylabel("fase (rad)")
    a.legend(loc="lower left", fontsize=7)
    b.set_xlabel("f / fs")
    b.set_ylabel("τ (muestras)")
    b.set_ylim(0, 25)
    guardar(fig, "retardo")


# ---------------------------------------------------------------- respuesta ideal
@grafica
def ideal():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    wc = 2 * np.pi * 0.15
    k = np.arange(-30, 71)
    t = k - M
    hd = np.where(t == 0, wc / np.pi, np.sin(wc * t) / (np.pi * np.where(t == 0, 1, t)))
    a.plot(k, hd, "o", ms=1.8, color=G2, label="$h_d[k]$, infinita")
    dentro = (k >= 0) & (k < N)
    tallos(a, k[dentro], hd[dentro])
    a.axvspan(0, N - 1, color="0.94", zorder=0)
    a.plot([], [], "o-", ms=2, color="k", label=f"truncada a N = {N}")
    a.set_xlabel("k")
    a.legend(loc="upper right")
    guardar(fig, "ideal")


# ---------------------------------------------------------------- ventana: integral de convolución
@grafica
def ventana():
    fig, (a, b) = panel()
    th = np.linspace(-0.5, 0.5, 4001)
    fc = 0.15
    Hd = (np.abs(th) <= fc).astype(float)

    def W(f):
        x = np.pi * f
        with np.errstate(invalid="ignore", divide="ignore"):
            r = np.sin(N * x) / (N * np.sin(x))
        return np.where(np.abs(np.sin(x)) < 1e-12, 1.0, r)
    w0 = 0.13
    Wd = W(w0 - th)
    a.plot(th, Hd, color=G1, label="$H_d(\\theta)$")
    a.plot(th, Wd, color="k", lw=0.6, label="$W(\\omega_0-\\theta)$")
    a.fill_between(th, 0, Hd * Wd, color="0.75", lw=0)
    a.set_xlabel("θ / 2π")
    a.legend(loc="upper left", fontsize=7)
    a.set_ylim(-0.3, 1.15)
    f = np.linspace(0, 0.5, 600)
    paso = th[1] - th[0]
    Hw = [np.sum(Hd * W(x - th)) * paso * N for x in f]
    b.plot(f, Hw, color="k")
    b.plot([w0], [np.sum(Hd * Wd) * paso * N], "o", ms=3, color="k")
    b.annotate("ω₀: el área\nsombreada", (w0, np.sum(Hd * Wd) * paso * N), xytext=(0.25, 0.75), fontsize=7,
               arrowprops={"arrowstyle": "->", "lw": 0.5})
    b.set_xlabel("ω / 2π")
    b.set_ylabel("$H_w$")
    guardar(fig, "ventana")


# ---------------------------------------------------------------- Kaiser
@grafica
def kaiser():
    fig, (a, b) = panel()
    A = np.linspace(21, 110, 200)
    a.plot(A, [C.kaiser_beta(x) for x in A], color="k")
    a.axvline(50, color=G2, lw=0.5, ls=":")
    a.plot([80], [C.kaiser_beta(80)], "o", ms=3, color="k")
    a.set_xlabel("A (dB)")
    a.set_ylabel("β")
    for df, est in ((0.05, G1), (0.1, "k"), (0.2, G2)):
        b.plot(A, [C.kaiser_n(x, df) for x in A], color=est, label=f"Δf = {coma(df)}")
        for x in (40, 60, 80, 100):
            n = math.ceil(C.kaiser_n(x, df))
            n += 1 - n % 2
            h = signal.firwin(n, C.FP + df / 2, window=("kaiser", C.kaiser_beta(x)), fs=1)
            w, Hf = C.respuesta(h, 1 << 13)
            med = -20 * np.log10(np.abs(Hf[w >= C.FP + df]).max())
            b.plot([med], [n], "o", ms=2.5, mfc="white", mec=est)
    b.set_xlabel("A (dB); círculos: medida")
    b.set_ylabel("N")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "kaiser")


# ---------------------------------------------------------------- alternancia
@grafica
def minimax():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    w, e, ext = C.alternancias(HF)
    pas = w <= C.FP
    a.plot(w[pas], e[pas] * 1e4, color="k")
    a.plot(w[~pas], e[~pas] * 1e4, color="k")
    a.plot(w[ext], e[ext] * 1e4, "o", ms=2.5, mfc="white", mec="k")
    d = np.abs(e).max() * 1e4
    a.axhline(d, color=G2, ls=":", lw=0.6)
    a.axhline(-d, color=G2, ls=":", lw=0.6)
    a.axvspan(C.FP, C.FS, color="0.93")
    a.text(0.15, 0, "transición", ha="center", va="center")
    a.set_xlabel("f / fs")
    a.set_ylabel("E(ω) × 10⁴")
    a.set_title(f"{len(ext)} extremos alternados = M + 2", fontsize=7)
    guardar(fig, "minimax")


# ---------------------------------------------------------------- orden del equirrizado
@grafica
def orden():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    A = np.arange(40, 96, 5)
    est = [C.estimacion_pm(10 * 10 ** (-x / 20), 10 ** (-x / 20), 0.1) for x in A]
    real = [C.n_minimo_pm(x) for x in A]
    a.plot(A, est, color="k", label="estimación")
    a.plot(A, real, "o", ms=2.5, mfc="white", mec="k", label="mínimo con remez")
    a.plot([80], [N], "s", ms=3.5, color="k")
    a.annotate("26a", (80, N), xytext=(84, N - 12), arrowprops={"arrowstyle": "->", "lw": 0.5})
    a.set_xlabel("A (dB) con δp = 10·δs, Δf = 0,1")
    a.set_ylabel("N")
    a.legend(loc="upper left")
    guardar(fig, "orden")


# ---------------------------------------------------------------- error de los coeficientes
@grafica
def error_coef():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    b = 12
    e = C.cuantifica(HF, b) - HF
    w, E = C.respuesta(e)
    q = 2.0 ** -(b - 1)
    a.plot(w, np.abs(E) * 1e4, color="k", lw=0.5, label="|E(ω)| con B = 12")
    a.axhline(np.abs(e).sum() * 1e4, color=G1, ls="--", lw=0.7, label=r"$\Sigma|e_k|$")
    a.axhline(N * q / 2 * 1e4, color=G1, ls="-.", lw=0.7, label="N·q/2")
    a.axhline(math.sqrt(N / 12) * q * 1e4, color=G2, lw=1.2, label="√(N/12)·q")
    a.set_xlabel("f / fs")
    a.set_ylabel("× 10⁻⁴")
    a.legend(loc="upper right", ncol=2, fontsize=7)
    a.set_ylim(0, 120)
    guardar(fig, "error-coef")


# ---------------------------------------------------------------- suelo
@grafica
def suelo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    B = np.arange(8, 23)
    med = [-C.eliminada_db(C.cuantifica(HF, b)) for b in B]
    a.plot(B, med, "o", ms=2.5, mfc="white", mec="k", label="medida (freqz)")
    a.plot(B, [-C.suelo_rms_db(N, b) for b in B], color=G1, label="−suelo eficaz")
    a.plot(B, [-C.suelo_rms_db(N, b) - 8 for b in B], color=G1, ls=":", label="−(suelo + 8 dB)")
    a.axhline(-C.eliminada_db(HF), color="k", ls="--", lw=0.6, label="coma flotante")
    a.axvline(18, color=G2, lw=0.5)
    a.text(18.2, 45, "26a")
    a.set_xlabel("B (bits del coeficiente)")
    a.set_ylabel("atenuación (dB)")
    a.legend(loc="lower right", fontsize=7)
    guardar(fig, "suelo")


# ---------------------------------------------------------------- cota L1
@grafica
def cota_l1():
    fig, (a, b) = panel()
    pc = C.FIR.peor_caso()
    xs = pc + pc
    ys = np.array(C.FIR.fir(xs, frac=C.FIR.FRAC, wo=40)) / 32768
    rng = np.random.default_rng(3)
    xr = list(rng.integers(-32768, 32768, len(xs)))
    yr = np.array(C.FIR.fir(xr, wo=40)) / 32768
    n = np.arange(len(xs))
    a.plot(n, yr, color=G1, lw=0.6, label="x al azar")
    a.plot(n, ys, color="k", lw=0.8, label="peor caso")
    l1 = np.abs(C.H).sum()
    a.axhline(l1, color="k", ls="--", lw=0.6)
    a.axhline(-l1, color="k", ls="--", lw=0.6)
    a.axhline(1, color=G2, lw=0.5)
    a.set_xlabel("n")
    a.set_ylabel("y / fondo de escala")
    a.legend(loc="lower left", fontsize=7)
    Ns = np.arange(11, 102, 10)
    l1s = [np.abs(C.remez(k)).sum() for k in Ns]
    b.plot(Ns, np.ceil(np.log2(Ns)), color=G1, drawstyle="steps-mid", label="cota ingenua")
    b.plot(Ns, np.maximum(0, np.ceil(np.log2(l1s))), "o", ms=2.5, mfc="white", mec="k", label="cota L1")
    b.set_xlabel("N")
    b.set_ylabel("bits sobre $W_x+W_c$")
    b.legend(loc="center right", fontsize=7)
    guardar(fig, "cota-l1")


# ---------------------------------------------------------------- ganancia de ruido
@grafica
def ruido():
    fig, (a, b) = panel()
    teo, med = [], []
    for n in (11, 21, 41, 81):
        for fc in (0.05, 0.1, 0.2, 0.3):
            h = signal.firwin(n, fc, fs=1)
            g, t = C.ganancia_ruido(h, 40_000, n)
            teo.append(t)
            med.append(g)
    a.plot([0, 0.7], [0, 0.7], color=G1, lw=0.6)
    a.plot(teo, med, "o", ms=2.5, mfc="white", mec="k")
    a.set_xlabel(r"$\Sigma h_k^2$")
    a.set_ylabel(r"$\sigma_y^2/\sigma_x^2$ medida")
    x = np.random.default_rng(9).uniform(-1, 1, 400)
    y = signal.lfilter(C.H, [1], x)
    b.plot(x[100:220], color=G2, lw=0.5, label="x, ruido blanco")
    b.plot(y[100:220], color="k", lw=0.8, label="y = h * x")
    b.set_xlabel("n")
    b.legend(loc="lower right", fontsize=7)
    guardar(fig, "ruido")


# ---------------------------------------------------------------- forma transpuesta
@grafica
def transpuesta():
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.5, 1]})
    h = np.array([1, 2, 3, 4, 3, 2, 1], dtype=float)
    n_t, L = 12, len(h)
    s = np.zeros((L + 1, n_t))
    x = np.zeros(n_t)
    x[2] = 1
    for n in range(n_t):
        prev = s[:, n - 1] if n else np.zeros(L + 1)
        for k in range(L):
            s[k, n] = prev[k + 1] + h[k] * x[n]
    a.imshow(s[:L], cmap="Greys", aspect="auto", origin="lower", vmin=0, vmax=5)
    for k in range(L):
        for n in range(n_t):
            if s[k, n]:
                a.text(n, k, f"{s[k, n]:g}", ha="center", va="center", fontsize=7,
                       color="white" if s[k, n] > 2.5 else "k")
    a.set_xlabel("n (ciclo)")
    a.set_ylabel("registro $s_k$")
    y_dir = np.convolve(x, h)[:n_t]
    tallos(b, np.arange(n_t), s[0], color="k")
    b.plot(np.arange(n_t), y_dir, "x", ms=3, color=G1)
    b.set_xlabel("n")
    b.set_ylabel("$y = s_0$ (×: directa)")
    guardar(fig, "transpuesta")


# ---------------------------------------------------------------- recursos
@grafica
def recursos():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    Ns = np.arange(5, 82)
    a.plot(Ns, Ns, color=G1, label="general: N")
    a.plot(Ns, np.ceil(Ns / 2), color="k", label="simétrico: ⌈N/2⌉")
    a.plot(Ns, np.floor((Ns + 1) / 4) + 1, color="k", ls=":", label="media banda, Hilbert: ≈ N/4")
    puntos = [(C.FIR.N, "a_dsp_ecp5", "s", "26a (ECP5)"), (C.SIS.N, "e9_dsp_ecp5", "^", "26-e9 sistólico"),
              (C.HIL.N, "e10_dsp_ecp5", "D", "26-e10 Hilbert"), (C.FIR.N, "a_dsp_kria", "o", "26a (Vivado)")]
    cif = C.cifras()
    for n, clave, mk, et in puntos:
        if clave in cif:
            a.plot([n], [int(cif[clave])], mk, ms=3.5, mfc="white", mec="k", label=et)
    a.set_xlabel("N (tomas)")
    a.set_ylabel("multiplicadores")
    a.legend(loc="upper left", fontsize=7, ncol=2)
    guardar(fig, "recursos")


if __name__ == "__main__":
    for nombre in sys.argv[1:] or list(GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("png/26-g-" + nombre.replace("_", "-") + ".png")
