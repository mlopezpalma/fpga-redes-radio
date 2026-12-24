"""Gráficas pequeñas del capítulo 40: una debajo de cada ecuación destacada.

Paneles de 4,6 × 1,8 in, letra de 7 pt, negro y grises, 300 ppp y coma decimal. Los números salen de
calculos/cap40.py, que importa los modelos de hdl/40a-complementario y hdl/40b-kalman.
Salida: png/40-g-<nombre>.png.   Uso: python figuras/40_graficas.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.dont_write_bytecode = True

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402

from calculos import cap40 as C  # noqa: E402

plt.rcParams.update({"font.size": 7, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "xtick.labelsize": 7, "ytick.labelsize": 7, "axes.labelsize": 7,
                     "lines.linewidth": 0.9, "xtick.major.width": 0.5, "ytick.major.width": 0.5})
PNG = Path(__file__).resolve().parent / "png"
GRAFICAS = {}
G1, G2 = "0.45", "0.7"
MPU, ICM = C.IMU["mpu"], C.IMU["icm"]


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
    fig.savefig(PNG / f"40-g-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- ultrasonidos y LIDAR
@grafica
def ultrasonidos():
    fig, (a, b) = panel()
    t = np.linspace(-10, 40, 100)
    c = [C.c_sonido(v) for v in t]
    a.plot(t, c, "k")
    a.plot([20], [C.c_sonido(20)], "o", ms=3, color="k")
    a.annotate("20 °C", (20, C.c_sonido(20)), xytext=(4, -10), textcoords="offset points")
    a.set_xlabel("temperatura T (°C)")
    a.set_ylabel("c (m/s)")
    d = np.linspace(0.02, 4, 100)
    for tt, ls in ((0, "-"), (35, "--")):
        err = d * (C.c_sonido(tt) / C.c_sonido(20) - 1) * 1000
        b.plot(d, err, "k", ls=ls, label=f"aire a {tt} °C")
    b.axhline(0, color=G2, lw=0.6)
    b.set_xlabel("distancia real (m)")
    b.set_ylabel("error con c(20 °C) (mm)")
    b.legend(loc="lower left")
    guardar(fig, "ultrasonidos")


@grafica
def triangulacion():
    fig, (a, b) = panel()
    d = np.linspace(0.15, 6, 200)
    for f, bb, ls in ((3e-3, 25e-3, "-"), (3e-3, 50e-3, "--"), (6e-3, 50e-3, ":")):
        a.plot(d, f * bb / d * 1e6, "k", ls=ls, label=f"f = {f * 1e3:g} mm, b = {bb * 1e3:g} mm")
        b.plot(d, d * d / (f * bb) * 5e-6 * 1000, "k", ls=ls)
    a.set_xlabel("distancia d (m)")
    a.set_ylabel("posición x en el sensor (µm)")
    a.set_yscale("log")
    a.legend(loc="upper right", fontsize=7)
    b.set_xlabel("distancia d (m)")
    b.set_ylabel("δd por píxel de 5 µm (mm)")
    b.set_yscale("log")
    guardar(fig, "triangulacion")


# ---------------------------------------------------------------- IMU
@grafica
def imu():
    fig, (a, b) = panel()
    n = 60 * C.FS_HZ
    t = np.arange(n) * C.T
    y = C.giroscopo(n, MPU["N"], K=C.K_RRW, semilla=4) + 0.4
    a.plot(t, y, color=G2, lw=0.3, label="ω medida")
    medias = np.convolve(y, np.ones(200) / 200, mode="same")
    a.plot(t[100:-100], medias[100:-100], "k", lw=0.9, label="media de 2 s")
    a.axhline(0.4, color="k", ls=":", lw=0.6)
    a.set_xlabel("t (s)")
    a.set_ylabel("ω en reposo (°/s)")
    a.legend(loc="upper right", ncol=2, fontsize=7)
    tl = np.arange(20 * 3600 // 10) * 10.0
    rng = np.random.default_rng(2)
    for k in range(4):
        bb = np.cumsum(rng.normal(0, C.K_RRW * math.sqrt(10), len(tl)))
        b.plot(tl / 3600, bb, color=G1 if k else "k", lw=0.6)
    b.set_xlabel("t (h)")
    b.set_ylabel("sesgo b(t) − b(0) (°/s)")
    guardar(fig, "imu")


@grafica
def arw():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    n, m = 60 * C.FS_HZ, 200
    rng = np.random.default_rng(5)
    th = np.cumsum(rng.normal(0, C.sigma_g(MPU["N"]), (m, n)), axis=1) * C.T
    t = np.arange(1, n + 1) * C.T
    for k in range(25):
        a.plot(t, th[k], color=G2, lw=0.4)
    a.plot(t, th.std(axis=0), "k", lw=0.9, label="desviación de 200 caminos")
    a.plot(t, MPU["N"] * np.sqrt(t), "k--", lw=0.9, label="N√t")
    a.plot(t, -MPU["N"] * np.sqrt(t), "k--", lw=0.9)
    a.set_xlabel("t (s)")
    a.set_ylabel("ángulo integrado (°)")
    a.legend(loc="lower left", ncol=2)
    guardar(fig, "arw")


@grafica
def allan():
    fig, (a, b) = panel(gridspec_kw={"width_ratios": [1.5, 1]})
    n = 30 * C.FS_HZ
    y = C.giroscopo(n, MPU["N"], semilla=6)
    t = np.arange(n) * C.T
    a.plot(t, y, color=G2, lw=0.3)
    m = 5 * C.FS_HZ
    for k in range(n // m):
        a.plot([k * 5, (k + 1) * 5], [y[k * m:(k + 1) * m].mean()] * 2, "k", lw=1.2)
    a.set_xlabel("t (s)")
    a.set_ylabel("ω (°/s)")
    a.set_ylim(-0.15, 0.15)
    a.set_title("medias ȳₖ de τ = 5 s", fontsize=7)
    d = np.diff([y[k * m:(k + 1) * m].mean() for k in range(n // m)])
    b.bar(range(len(d)), d * 1000, color=G1)
    b.axhline(0, color="k", lw=0.5)
    b.set_xlabel("k")
    b.set_ylabel("ȳₖ₊₁ − ȳₖ (m°/s)")
    guardar(fig, "allan")


@grafica
def allan_ruidos():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    tau = np.logspace(-2, 4, 200)
    N, K, B = 0.005, 1e-3, 3e-3
    a.loglog(tau, N / np.sqrt(tau), "k--", lw=0.7, label="ruido blanco N/√τ")
    a.loglog(tau, K * np.sqrt(tau / 3), "k:", lw=0.9, label="paseo del sesgo K√(τ/3)")
    a.loglog(tau, np.full_like(tau, 0.664 * B), color=G1, lw=0.7, label="inestabilidad 0,664·B")
    a.loglog(tau, np.sqrt(N ** 2 / tau + K ** 2 * tau / 3 + (0.664 * B) ** 2), "k", lw=1.1, label="suma")
    a.set_xlabel("τ (s)")
    a.set_ylabel("σ(τ) (°/s)")
    a.set_ylim(5e-4, 0.3)
    a.legend(loc="upper center", fontsize=7, ncol=2)
    guardar(fig, "allan-ruidos")


@grafica
def inclinacion():
    fig, (a, b) = panel()
    al = np.linspace(0, 0.5, 100)
    a.plot(al, np.degrees(np.arctan(al)), "k")
    a.plot(al, np.degrees(al), "k--", lw=0.6, label="a/g")
    a.set_xlabel("aceleración lineal a (g)")
    a.set_ylabel("error de θₐ (°)")
    a.legend(loc="upper left")
    for p, ls in ((MPU, "-"), (ICM, "--")):
        fs = np.logspace(0, 3, 50)
        b.loglog(fs, np.degrees(p["Na"] * np.sqrt(fs)), "k", ls=ls, label=p["nombre"])
    b.set_xlabel("muestras por segundo")
    b.set_ylabel("σ de θₐ por muestra (°)")
    b.legend(loc="upper left", fontsize=7)
    guardar(fig, "inclinacion")


# ---------------------------------------------------------------- filtro complementario
@grafica
def complementario():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    tau = 2.55
    w = np.logspace(-3, 2, 300) * 2 * np.pi
    hl = 1 / np.abs(1 + 1j * w * tau)
    hh = np.abs(1j * w * tau / (1 + 1j * w * tau))
    f = w / (2 * np.pi)
    a.semilogx(f, hl, "k", label="paso bajo |H_L|: acelerómetro")
    a.semilogx(f, hh, "k--", label="paso alto |H_H|: giróscopo")
    a.semilogx(f, np.abs(1 / (1 + 1j * w * tau) + 1j * w * tau / (1 + 1j * w * tau)), color=G1, lw=2,
               alpha=0.6, label="|H_L + H_H| = 1")
    a.axvline(1 / (2 * np.pi * tau), color=G2, lw=0.6)
    a.text(1 / (2 * np.pi * tau) * 1.2, 0.15, "1/(2πτ)")
    a.set_xlabel("frecuencia (Hz), τ = 2,55 s")
    a.set_ylabel("módulo")
    a.legend(loc="center right", fontsize=7)
    guardar(fig, "complementario")


@grafica
def comp_discreto():
    fig, (a, b) = panel()
    n = np.arange(0, 60)
    for k, ls in ((3, "-"), (4, "--")):
        m = C.COMP.Complementario(k=k)
        y = [0] + [m.paso(0, 100000) for _ in n[1:]]
        a.plot(n, np.array(y) / 1000, "k", ls=ls, label=f"K = {k}, τ = {2 ** k - 1} muestras")
        a.plot(n, 100 * (1 - np.exp(-n / (2 ** k - 1))), color=G2, lw=2, alpha=0.6)
    a.set_xlabel("muestra n")
    a.set_ylabel("θ (miles de pasos)")
    a.legend(loc="lower right", fontsize=7)
    kk = np.arange(1, 13)
    b.semilogy(kk, (2.0 ** kk - 1), "ko", ms=3, label="τ/T = 2ᴷ − 1")
    b.semilogy(kk, 1 / (1 - (1 - 2.0 ** -kk)) - 1, "k", lw=0.5)
    b.set_xlabel("K")
    b.set_ylabel("τ (muestras)")
    b.legend(loc="upper left")
    guardar(fig, "comp-discreto")


@grafica
def tau_optimo():
    fig, a = plt.subplots(figsize=(4.6, 1.8))
    sa, sg = C.sigma_ta(MPU["Na"]), C.sigma_g(MPU["N"])
    tau = np.logspace(-1.5, 2, 200)
    a.loglog(tau, np.sqrt(sa ** 2 * C.T / (2 * tau)), "k--", lw=0.7, label="acelerómetro σₐ²T/2τ")
    a.loglog(tau, np.sqrt(sg ** 2 * C.T * tau / 2), "k:", lw=0.9, label="giróscopo σ_g²Tτ/2")
    a.loglog(tau, np.sqrt(C.var_comp_aprox(tau, sa, sg)), "k", lw=1.1, label="suma")
    ts = C.tau_optimo(sa, sg)
    a.plot([ts], [math.sqrt(C.var_comp_aprox(ts, sa, sg))], "ko", ms=3.5)
    a.annotate("τ* = σₐ/σ_g", (ts, math.sqrt(C.var_comp_aprox(ts, sa, sg))), xytext=(0, 9),
               textcoords="offset points", ha="center")
    a.set_xlabel("τ (s), MPU-6050 a 100 muestras/s")
    a.set_ylabel("σ del ángulo (°)")
    a.legend(loc="upper center", fontsize=7, ncol=3)
    a.set_ylim(1e-3, 0.2)
    guardar(fig, "tau-optimo")


# ---------------------------------------------------------------- Kalman de un estado
@grafica
def kalman_1d():
    fig, (a, b) = panel()
    k = np.linspace(0, 1, 200)
    for pm, ls in ((1.0, "-"), (0.25, "--")):
        v = (1 - k) ** 2 * pm + k ** 2 * 1.0
        a.plot(k, v, "k", ls=ls, label=f"P⁻ = {coma(pm)}·R")
        ko = pm / (pm + 1)
        a.plot([ko], [(1 - ko) ** 2 * pm + ko ** 2], "ko", ms=3)
    a.set_xlabel("ganancia K")
    a.set_ylabel("varianza / R")
    a.legend(loc="upper center")
    pm = np.logspace(-2, 2, 100)
    b.semilogx(pm, pm / (pm + 1), "k")
    b.set_xlabel("P⁻/R")
    b.set_ylabel("K = P⁻/(P⁻ + R)")
    guardar(fig, "kalman-1d")


@grafica
def kalman_estacionario():
    fig, (a, b) = panel()
    q, r = 1e-3, 1.0
    for p0, ls in ((10, "-"), (1, "--"), (1e-3, ":")):
        ks, ps = C.kalman1d(q, r, p0, 300)
        a.semilogy(ps, "k", ls=ls, label=f"P₀ = {coma(p0)}")
    a.axhline(C.p_estacionaria(q, r), color=G1, lw=1.5, alpha=0.6)
    a.set_xlabel("muestra k")
    a.set_ylabel("P⁻ₖ (Q = 10⁻³, R = 1)")
    a.legend(loc="upper right", fontsize=7)
    qq = np.logspace(-8, 0, 100)
    pinf = qq / 2 + np.sqrt(qq * qq / 4 + qq)
    b.loglog(qq, pinf / (pinf + 1), "k", label="exacta")
    b.loglog(qq, np.sqrt(qq), "k--", lw=0.7, label="√(Q/R)")
    b.set_xlabel("Q/R")
    b.set_ylabel("K∞")
    b.legend(loc="upper left")
    guardar(fig, "kalman-estacionario")


# ---------------------------------------------------------------- Kalman de 40b
def _corrida():
    if not hasattr(_corrida, "r"):
        w, z, v = C.datos_balanceo(3000)
        _corrida.r = C.corre_kalman(w, z)
    return _corrida.r


@grafica
def kalman_prediccion():
    fig, (a, b) = panel()
    r = _corrida()
    n = np.arange(len(r["k0"])) * C.T
    a.semilogy(n, r["p"][:, 0], "k", label="P₀₀ (pasos²)")
    a.semilogy(n, r["p"][:, 2], "k--", label="P₁₁ (LSB²)")
    a.semilogy(n, np.abs(r["p"][:, 1]) + 1e-9, color=G1, label="|P₀₁|")
    a.set_xlabel("t (s)")
    a.set_ylabel("covarianza")
    a.set_xlim(0, 30)
    a.legend(loc="upper right", fontsize=7)
    m = C.KAL.Kalman()
    w, z, _ = C.datos_balanceo(40)
    pre, post = [], []
    for k in range(20):
        p00 = m.p00 - 2 * m.p01 + m.p11 + m.q00
        pre.append(p00 / 2 ** 16)
        m.paso(int(w[k]), int(z[k]))
        post.append(m.p00 / 2 ** 16)
    xs, ys = [], []
    for k in range(20):
        xs += [k, k + 1]
        ys += [pre[k], post[k]]
    b.semilogy(xs[2:], ys[2:], "k", lw=0.8)
    b.semilogy(range(1, 20), pre[1:], "k^", ms=2.5, label="tras predecir")
    b.semilogy(range(2, 21), post[1:], "kv", ms=2.5, label="tras corregir")
    b.set_xlabel("muestra")
    b.set_ylabel("P₀₀ (pasos²)")
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "kalman-prediccion")


@grafica
def kalman_correccion():
    fig, (a, b) = panel()
    r = _corrida()
    t = np.arange(len(r["k0"])) * C.T
    a.plot(t, r["b"], "k")
    a.axhline(300, color=G1, ls="--", lw=0.6)
    a.set_xlabel("t (s)")
    a.set_ylabel("sesgo estimado (LSB)")
    a.set_xlim(0, 10)
    a.set_ylim(-100, 700)
    b.semilogy(t, r["k0"], "k", label="K₀")
    b.semilogy(t, np.abs(r["k1"]) + 1e-12, "k--", label="|K₁|")
    b.set_xlabel("t (s)")
    b.set_ylabel("ganancia")
    b.legend(loc="upper right")
    guardar(fig, "kalman-correccion")


# ---------------------------------------------------------------- coma fija
@grafica
def cuantificacion_q():
    fig, (a, b) = panel()
    fps = np.arange(0, 21)
    q = C.KAL.Q11 / 2 ** C.KAL.FP
    qq = np.round(q * 2.0 ** fps) / 2.0 ** fps
    a.semilogy(fps, np.maximum(qq, 1e-7), "ko", ms=3, label="Q₁₁ guardado")
    a.axhline(q, color=G1, ls="--", lw=0.7, label="Q₁₁ de diseño")
    a.semilogy(fps, 2.0 ** -fps, "k:", lw=0.7, label="LSB = 2⁻ᶠᴾ")
    a.set_ylim(1e-6, 2)
    a.set_xlabel("bits fraccionarios FP")
    a.set_ylabel("LSB²")
    a.legend(loc="upper right", fontsize=7)
    for fp, ls in ((0, ":"), (4, "--"), (16, "-")):
        r = C.kalman_fp(fp, n=4000)
        b.semilogy(np.arange(4000) * C.T, r["p"][:, 2], "k", ls=ls, label=f"FP = {fp}")
    b.set_xlabel("t (s)")
    b.set_ylabel("P₁₁ (LSB²)")
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "cuantificacion-q")


@grafica
def truncamiento():
    fig, (a, b) = panel()
    rng = np.random.default_rng(8)
    w = np.round(rng.normal(0, 6.55, 6000)).astype(int)      # robot quieto: solo ruido
    z = np.round(5000 + rng.normal(0, 3000, 6000)).astype(int)
    ks = np.arange(2, 11)
    for red, mk, lab in ((False, "o", "truncando"), (True, "s", "redondeando")):
        e = [np.mean(C.corre_comp(w, z, k=k, redondear=red, fs=0)[3000:] - z[3000:]) for k in ks]
        a.plot(ks, e, "k" + mk, ms=3, mfc="white" if red else "k", label=lab)
    a.plot(ks, -(2.0 ** (ks - 1)), "k--", lw=0.6, label="−q/(2·2⁻ᴷ)")
    a.set_xlabel("K (FS = 0)")
    a.set_ylabel("error medio (pasos)")
    a.legend(loc="lower left", fontsize=7)
    m1, m2 = C.COMP.Complementario(k=6, fs=0, redondear=False), C.COMP.Complementario(k=6, fs=0)
    y1 = [m1.paso(0, 1000) for _ in range(800)]
    y2 = [m2.paso(0, 1000) for _ in range(800)]
    b.plot(y1, "k", label="truncando")
    b.plot(y2, color=G1, label="redondeando")
    b.axhline(1000, color=G2, lw=0.6)
    b.set_xlabel("muestra")
    b.set_ylabel("θ (pasos), z = 1000")
    b.legend(loc="lower right")
    guardar(fig, "truncamiento")


# ---------------------------------------------------------------- anomalías
@grafica
def nis():
    fig, (a, b) = panel()
    g = np.linspace(0, 25, 200)
    pfa = [C.prob_falsa(x) for x in g]
    a.semilogy(g, pfa, "k")
    for x in (9, 16):
        a.plot([x], [C.prob_falsa(x)], "ko", ms=3)
        a.annotate(f"γ = {x}", (x, C.prob_falsa(x)), xytext=(4, 4), textcoords="offset points")
    a.set_xlabel("umbral γ")
    a.set_ylabel("P(ν²/S > γ)")
    rng = np.random.default_rng(1)
    x = rng.normal(0, 1, 200000) ** 2
    b.hist(x, bins=np.linspace(0, 12, 49), density=True, color=G2, label="ν²/S simulado")
    xx = np.linspace(0.05, 12, 200)
    b.plot(xx, np.exp(-xx / 2) / np.sqrt(2 * np.pi * xx), "k", label="χ² de 1 grado")
    b.set_yscale("log")
    b.set_xlabel("ν²/S")
    b.set_ylabel("densidad")
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "nis")


if __name__ == "__main__":
    for nombre in (sys.argv[1:] or GRAFICAS):
        GRAFICAS[nombre.replace("-", "_")]()
        print("ok", nombre)
