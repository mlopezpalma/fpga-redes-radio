"""Figuras grandes del capítulo 40: varianza de Allan de dos IMU simuladas con los datos de sus hojas, error del
complementario frente a τ, los dos filtros sobre el mismo balanceo, la covarianza en coma fija, la prueba de
anomalías, la arquitectura de 40b y los diagramas de tiempos de las trazas del banco.

Negro y grises, 300 ppp, ancho ≤ 5,5 in, letra ≥ 7 pt. Salida: png/35-<nombre>.png.
Uso: python figuras/40_figuras.py [nombre ...]
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

from calculos import cap40 as C  # noqa: E402
import ondas  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
MPU, ICM = C.IMU["mpu"], C.IMU["icm"]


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
    fig.savefig(PNG / f"40-{nombre}.png", dpi=300)
    plt.close(fig)


# ---------------------------------------------------------------- Allan
@figura
def allan():
    fig, a = plt.subplots(figsize=(5.2, 2.8))
    taus = np.logspace(-2, 3.3, 40)
    n = 4 * 3600 * C.FS_HZ
    for p, mk, sem in ((MPU, "o", 11), (ICM, "s", 12)):
        y = C.giroscopo(n, p["N"], semilla=sem)
        s = C.allan(y, C.FS_HZ, taus)
        a.loglog(taus, s, "k" + mk, ms=3, mfc="white" if mk == "s" else "k",
                 label=f"{p['nombre']} simulado, N = {coma(p['N'])} °/s/√Hz")
        a.loglog(taus, C.allan_teo(taus, p["N"]), "k", lw=0.6)
    a.loglog(taus[20:], C.K_RRW * np.sqrt(taus[20:] / 3), "k:", lw=0.8, label="K√(τ/3), con el K supuesto")
    a.axvline(1, color=G2, lw=0.5)
    a.set_xlabel("τ (s)")
    a.set_ylabel("desviación de Allan σ(τ) (°/s)")
    a.set_ylim(3e-3, 1)
    a.legend(loc="upper center", fontsize=7)
    guardar(fig, "allan")


# ---------------------------------------------------------------- complementario frente a τ
@figura
def tau_optimo():
    fig, a = plt.subplots(figsize=(5.2, 2.6))
    ks = np.arange(3, 13)
    tau_k = (2.0 ** ks - 1) * C.T
    tt = np.logspace(-1.5, 1.7, 100)
    for imu, mk in (("mpu", "o"), ("icm", "s")):
        p = C.IMU[imu]
        sa, sg = C.sigma_ta(p["Na"]), C.sigma_g(p["N"])
        al = tt / (tt + C.T)
        a.loglog(tt, np.sqrt(C.var_comp(al, sa, sg)), "k", lw=0.7, label="teoría" if imu == "mpu" else None)
        w, z, v = C.datos_balanceo(8000, imu=imu)
        med = [np.std(C.corre_comp(w, z, k=k, b0=300)[3000:] - v[3000:]) / C.PASOS_GRADO for k in ks]
        a.loglog(tau_k, med, "k" + mk, ms=3.2, mfc="white" if imu == "icm" else "k",
                 label=f"{p['nombre']}: 40a, K = 3…12")
        ts = C.tau_optimo(sa, sg)
        a.plot([ts], [math.sqrt(C.var_comp(ts / (ts + C.T), sa, sg))], "k*", ms=7)
    a.set_xlabel("constante de tiempo τ = T(2ᴷ − 1) (s)")
    a.set_ylabel("σ del error de ángulo (°)")
    a.legend(loc="upper center")
    guardar(fig, "tau-optimo")


# ---------------------------------------------------------------- los dos filtros
@figura
def fusion():
    n = 3000
    w, z, v = C.datos_balanceo(n, sesgo=300.0)
    t = np.arange(n) * C.T
    gir = np.cumsum(w) / C.PASOS_GRADO
    comp0 = C.corre_comp(w, z, b0=0) / C.PASOS_GRADO
    comp = C.corre_comp(w, z, b0=300) / C.PASOS_GRADO
    kal = C.corre_kalman(w, z)
    vv = v / C.PASOS_GRADO
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.8), sharex=True)
    a.plot(t, z / C.PASOS_GRADO, color=G2, lw=0.4, label="acelerómetro z")
    a.plot(t, gir, "k:", lw=0.9, label="giróscopo integrado")
    a.plot(t, vv, "k", lw=0.9, label="ángulo verdadero")
    a.set_ylabel("ángulo (°)")
    a.legend(loc="upper left", ncol=3, fontsize=7)
    a.set_xlim(0, 30)
    b.plot(t, comp0 - vv, color=G1, lw=0.7, label="40a sin calibrar (b₀ = 0)")
    b.plot(t, comp - vv, "k--", lw=0.6, label="40a con b₀ = 300 LSB")
    b.plot(t, kal["th"] / C.PASOS_GRADO - vv, "k", lw=0.7, label="40b Kalman")
    b.set_ylim(-1, 7)
    b.set_xlabel("t (s)")
    b.set_ylabel("error (°)")
    b.legend(loc="upper right", fontsize=7)
    guardar(fig, "fusion")


# ---------------------------------------------------------------- coma fija
@figura
def cuantificacion():
    fig, (a, b) = plt.subplots(2, 1, figsize=(5.2, 3.6), sharex=True)
    for fp, ls, g in ((0, ":", "k"), (4, "--", "k"), (16, "-", "k")):
        r = C.kalman_fp(fp)
        t = np.arange(len(r["b"])) * C.T
        a.plot(t, r["b"], color=g, ls=ls, lw=0.8, label=f"FP = {fp}")
        b.semilogy(t, r["p"][:, 2], color=g, ls=ls, lw=0.8)
    a.axhline(300, color=G2, lw=0.5)
    a.axhline(400, color=G2, lw=0.5)
    a.set_ylim(250, 450)
    a.set_ylabel("sesgo estimado (LSB)")
    a.legend(loc="upper left", ncol=3)
    b.set_ylabel("P₁₁ (LSB²)")
    b.set_xlabel("t (s); el sesgo salta de 300 a 400 LSB a los 60 s")
    b.set_ylim(0.5, 100)
    guardar(fig, "cuantificacion")


# ---------------------------------------------------------------- anomalías
def nis_corrida(w, z):
    m = C.KAL.Kalman()
    nis, anom = [], []
    for a, c in zip(w, z):
        thp = m.th + (int(a) << C.KAL.FS) - m.b
        p00 = m.p00 - 2 * m.p01 + m.p11 + m.q00
        y = ((int(c) << C.KAL.FS) - thp) / 2 ** C.KAL.FS
        nis.append(y * y / ((p00 + m.r) / 2 ** m.fp))
        anom.append(m.paso(int(a), int(c))[2])
    return np.array(nis), np.array(anom)


@figura
def nis():
    n = 1200
    golpes = (600, 601, 602, 900)
    w, z, v = C.datos_balanceo(n, golpes=golpes)
    nis, anom = nis_corrida(w, z)
    t = np.arange(n) * C.T
    fig, a = plt.subplots(figsize=(5.2, 2.4))
    a.semilogy(t, nis, color=G1, lw=0.5, label="ν²/S")
    a.axhline(C.KAL.GAMMA, color="k", ls="--", lw=0.7, label=f"γ = {C.KAL.GAMMA}")
    idx = np.where(anom == 1)[0]
    a.plot(t[idx], nis[idx], "kv", ms=4, label="anomalía: no corrige")
    a.set_xlim(2, 12)
    a.set_ylim(1e-5, 1e9)
    a.set_xlabel("t (s); golpes a los 6,00–6,02 s y a los 9,00 s")
    a.set_ylabel("innovación normalizada")
    a.legend(loc="upper left", ncol=3, fontsize=7)
    guardar(fig, "nis")


# ---------------------------------------------------------------- arquitectura de 40b
def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})


@figura
def arquitectura_kalman():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    a.set_xlim(0, 12)
    a.set_ylim(0, 6.6)
    a.axis("off")
    est = [("REPOSO", "θ⁻, P⁻:\nsumas"), ("PRED", "y = z − θ⁻\nS = P₀₀⁻ + R"), ("INNOV\nNIS1·NIS2", "y²·2ᶠᴾ > γS ?\n(multiplicador)"),
           ("DIV0", "K₀ = P₀₀⁻/S\n24 ciclos"), ("DIV1", "K₁ = P₀₁⁻/S\n28 ciclos"), ("PROD", "5 productos\n7 ciclos")]
    for i, (e, d) in enumerate(est):
        x = 0.1 + i * 1.98
        caja(a, x, 4.9, 1.7, 1.1, f"{e}\n{d}", gris="0.92" if i in (3, 4) else "white", fs=7)
        if i:
            flecha(a, x - 0.28, 5.45, x, 5.45)
    a.text(6.0, 6.3, f"máquina de estados: una muestra en {C.latencia_traza()} ciclos (traza del banco)",
           ha="center", fontsize=7)
    a.annotate("", (11.9, 4.6), (5.5, 4.6), arrowprops={"arrowstyle": "->", "lw": 0.7, "ls": "--"})
    a.text(8.6, 4.25, "anomalía: salta a FIN sin corregir", ha="center", fontsize=7)
    caja(a, 0.3, 1.6, 2.6, 1.8, "registros\nθ, b (48 bits, Q32.16)\nP₀₀, P₀₁, P₁₁\n(48 bits, FP = 16)")
    caja(a, 3.6, 2.6, 2.5, 0.8, "ma: K₀, K₁ o y\n(25 bits)")
    caja(a, 3.6, 1.5, 2.5, 0.8, "mb: y, P₀₀⁻ o P₀₁⁻\n(48 bits)")
    caja(a, 6.8, 1.8, 1.6, 1.3, "×\n25 × 48\nregistrado", gris="0.85")
    flecha(a, 6.1, 3.0, 6.8, 2.6)
    flecha(a, 6.1, 1.9, 6.8, 2.3)
    caja(a, 9.0, 1.8, 2.7, 1.3, "redondeo y ≫ 24 o 28\nsuma o resta\nal registro")
    flecha(a, 8.4, 2.45, 9.0, 2.45)
    a.annotate("", (1.6, 1.6), (10.35, 1.8), arrowprops={"arrowstyle": "->", "lw": 0.7,
                                                         "connectionstyle": "angle,angleA=-90,angleB=0,rad=0"})
    caja(a, 3.6, 0.1, 5.0, 0.8, "divisor con resto: un bit del cociente por ciclo\n(resta y desplazamiento de 49 bits)",
         gris="0.92", fs=7)
    a.text(10.3, 0.5, "DSP: el producto\nLUT: sumas, restas\ny comparaciones", ha="center", fontsize=7)
    guardar(fig, "arquitectura-kalman", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos
@figura
def ondas_kalman():
    ondas.dibujar("40b-kalman-muestra", PNG / "40-ondas-kalman.png",
                  [("clk", "reloj"), ("val_ent", "bit"), ("est", "bus"), ("c", "bus"), ("val_sal", "bit"),
                   ("k0", "bus"), ("anom", "bit")], desde=0, hasta=76, ancho_in=5.4, formato="d")


@figura
def ondas_complementario():
    ondas.dibujar("40a-complementario-escalon", PNG / "40-ondas-complementario.png",
                  [("clk", "reloj"), ("rst", "bit"), ("val_ent", "bit"), ("z", "bus"), ("theta", "analogica"),
                   ("val_sal", "bit")], desde=0, hasta=30, ancho_in=5.2, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
