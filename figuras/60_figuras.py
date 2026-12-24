"""Figuras grandes del capítulo 60 (radio cognitiva), en negro y grises, 300 ppp, ancho ≤ 5,5 in.

Los datos salen de los modelos bit a bit (hdl/60a-cfar, hdl/60b-radio-cognitiva), de evidencia/60-sim.json,
de la evidencia del banco (60b-banco.json: la cadena en la FPGA simulada; 60b-ecp5-85k.json) y de las trazas
de la simulación para los diagramas de tiempos.
Salida: png/54-<nombre>.png.   Uso: python figuras/60_figuras.py [nombre ...]
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "hdl" / "60b-radio-cognitiva"))
sys.dont_write_bytecode = True

import matplotlib  # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from herramientas import despeje  # noqa: E402,F401  (aparta los textos que pisan el dibujo)
import numpy as np  # noqa: E402
from matplotlib.patches import FancyBboxPatch  # noqa: E402

import ondas  # noqa: E402
from calculos import cap60 as C  # noqa: E402

plt.rcParams.update({"font.size": 7.5, "font.family": "DejaVu Sans", "mathtext.fontset": "stix",
                     "axes.linewidth": 0.6, "legend.fontsize": 7, "legend.frameon": False,
                     "lines.linewidth": 0.8})
PNG = Path(__file__).resolve().parent / "png"
FIG = {}
G1, G2 = "0.45", "0.75"
MARCAS = {"AM": "o", "FM": "s", "QPSK": "^", "OFDM": "D", "LoRa": "v"}
SIM = C.leer("60-sim.json") or {}
BANCO = C.leer("trazas/60b-banco.json") or {}


def figura(f):
    FIG[f.__name__] = f
    return f


def coma(v, _=None):
    return f"{v:g}".replace(".", ",").replace("-", "−")


def guardar(fig, nombre, comas=True, rect=(0, 0, 1, 1)):
    for a in fig.axes:
        if a.axison:
            a.spines[["top", "right"]].set_visible(False)
            if comas and a.get_xscale() == "linear":
                a.xaxis.set_major_formatter(plt.FuncFormatter(coma))
            if comas and a.get_yscale() == "linear":
                a.yaxis.set_major_formatter(plt.FuncFormatter(coma))
    fig.tight_layout(pad=0.4, rect=rect)
    fig.savefig(PNG / f"60-{nombre}.png", dpi=300)
    plt.close(fig)


def caja(a, x, y, w, h, texto, gris="white", fs=7):
    a.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08",
                               fc=gris, ec="k", lw=0.7))
    a.text(x + w / 2, y + h / 2, texto, ha="center", va="center", fontsize=fs)


def flecha(a, x0, y0, x1, y1, texto=None, dx=0.0, dy=0.12, ha="center"):
    a.annotate("", (x1, y1), (x0, y0), arrowprops={"arrowstyle": "->", "lw": 0.7})
    if texto:
        a.text((x0 + x1) / 2 + dx, (y0 + y1) / 2 + dy, texto, ha=ha, fontsize=7)


# ---------------------------------------------------------------- arquitectura
@figura
def arquitectura():
    fig, a = plt.subplots(figsize=(5.4, 3.0))
    a.set_xlim(0, 13.5)
    a.set_ylim(0, 7.2)
    a.axis("off")
    a.text(0.0, 5.6, "ADC\n12 bits\nfs", va="center", fontsize=7)
    a.plot([1.0, 1.3, 1.3], [5.6, 5.6, 2.0], "k", lw=0.7)
    flecha(a, 1.3, 5.6, 1.7, 5.6)
    caja(a, 1.7, 4.7, 2.8, 1.8, "espectrómetro\n(soluciones/28-e10)\nFFT de 28a, N = 128\n|X|², 8 tramas",
         gris="0.92")
    flecha(a, 4.5, 5.6, 5.5, 5.6, "S[k]\n35 b", dy=0.12)
    caja(a, 5.5, 4.7, 2.6, 1.8, "CFAR (60a)\nRAM 128 × 35\nY; Z = Σ 8 refs.\n256·Y > TQ·Z", gris="0.8")
    flecha(a, 8.1, 5.6, 9.1, 5.6, "más-\ncara", dy=0.12)
    caja(a, 9.1, 4.7, 2.8, 1.8, "control\ncanal j más bajo\nFCW = j·2²⁷\nreset del DDC")
    flecha(a, 10.5, 4.7, 10.5, 3.35)
    a.text(10.65, 4.0, "FCW, reset", fontsize=7)
    flecha(a, 1.3, 2.0, 1.7, 2.0)
    caja(a, 1.7, 1.1, 2.8, 1.8, "DDC (44a)\nNCO 43a, mezclador\nCIC 29a ↓16\nFIR 26a ↓2", gris="0.92")
    flecha(a, 4.5, 2.0, 5.5, 2.0, "I, Q\nfs/32", dy=0.12)
    caja(a, 5.5, 1.1, 2.6, 1.8, "rasgos (60b)\n1 DSP, 23 productos\n15 sumas\nlog₂ de Mitchell",
         gris="0.8")
    flecha(a, 8.1, 2.0, 9.1, 2.0, "8 × 8\nbits", dy=0.12)
    caja(a, 9.1, 1.1, 2.8, 1.8, "red densa (53a)\n8-16-5, 8 MAC\npesos de 8 bits", gris="0.92")
    a.plot([10.5, 10.5], [3.35, 2.9], "k", lw=0.7)
    flecha(a, 11.9, 2.0, 12.3, 2.0)
    a.text(12.35, 2.0, "canal\nclase\nt", va="center", fontsize=7)
    flecha(a, 11.9, 5.6, 12.3, 5.6)
    a.text(12.35, 5.6, "ocupa-\nción", va="center", fontsize=7)
    a.text(6.8, 0.35, "gris oscuro: diseños nuevos de este capítulo; gris claro: instanciados por su ruta",
           ha="center", fontsize=7)
    a.text(6.8, 6.9, "detección: una vez por barrido (1024 muestras)", ha="center", fontsize=7)
    a.text(6.8, 3.45, "clasificación: un canal ocupado tras otro", ha="center", fontsize=7)
    guardar(fig, "arquitectura", comas=False)


# ---------------------------------------------------------------- la banda y el CFAR
def banda_ejemplo():
    import banda
    import modelo
    rng = np.random.default_rng(5401)
    sen = [("AM", 3, 10.0), ("FM", 5, 0.0), ("QPSK", 8, 5.0), ("OFDM", 11, 15.0), ("LoRa", 13, -3.0)]
    x = banda.banda(sen, 1024, rng)
    return sen, modelo.espectro(x)


@figura
def banda():
    sen, S = banda_ejemplo()
    det, zs = C.CF.cfar(S)
    k = np.arange(C.CF.KMIN, C.CF.KMAX + 1)
    umb = C.CF.TQ / 256 * np.array(zs)
    m = C.CF.mascara(det)
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    ref = np.median(S[k])
    a.step(np.arange(0, 65), 10 * np.log10(S[:65] / ref), "k", where="mid", lw=0.7, label="espectro S[k] (8 tramas)")
    a.plot(k, 10 * np.log10(umb / ref), color=G1, lw=0.9, ls="--", label="umbral t·Z del CFAR")
    kd = k[np.array(det) == 1]
    a.plot(kd, 10 * np.log10(S[kd] / ref) + 1.5, "v", ms=3, color="k", label="bin detectado")
    for c in range(1, 16):
        a.axvline(4 * c - 2, color="0.88", lw=0.5, zorder=0)
        if (m >> (c - 1)) & 1:
            a.axvspan(4 * c - 2, 4 * c + 2, color="0.93", zorder=0)
    for clase, j, snr in sen:
        a.text(4 * j, 23, f"{clase}\n{coma(snr)} dB", ha="center", fontsize=7)
    a.set_xlim(0, 64)
    a.set_ylim(-8, 28)
    a.set_xlabel("bin k (canal j = k/4)")
    a.set_ylabel("dB sobre la mediana")
    a.legend(loc="lower center", bbox_to_anchor=(0.5, 1.0), fontsize=7, ncol=3)
    guardar(fig, "banda")


@figura
def pfa():
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.3))
    p = SIM["pfa"]
    t = np.linspace(0.15, 0.55, 200)
    a.semilogy(t, [C.pfa_cfar(x) for x in t], "k", label="ecuación (M = 8, 2H = 8)")
    tq = np.array(p["tq"][:-1])
    a.semilogy(tq / 256, p["pfa"][:-1], "o", ms=2.5, mfc="white", mec="k", label="modelo de 60a")
    z = SIM["ruido"]
    a.semilogy([C.CF.TQ / 256], [z["pfa_todos"]], "s", ms=3.5, mfc=G2, mec="k", label="espectrómetro + 60a")
    pf = C.leer("trazas/60a-cfar-pfa.json")
    if pf:
        v = pf["falsas"] / pf["ensayos"]
        e = np.sqrt(pf["falsas"]) / pf["ensayos"]
        a.errorbar([C.CF.TQ / 256], [v], yerr=[[e], [e]], fmt="^", ms=3.5, color="k", capsize=2,
                   label="60a en la FPGA simulada")
    a.set_xlabel("t = TQ/256")
    a.set_ylabel("Pfa por bin")
    a.legend(fontsize=7, loc="lower left")
    f = np.array(z["falsas_por_bin"]) / z["n"]
    k = np.arange(C.CF.KMIN, C.CF.KMAX + 1)
    b.bar(k, 1e3 * f, width=0.8, color=G2, edgecolor="none")
    b.axhline(1e3 * C.pfa_cfar(C.CF.TQ / 256), color="k", lw=0.8, label="ecuación")
    b.axhline(1e3 * z["pfa_todos"], color="k", lw=0.8, ls="--", label="media medida")
    b.set_xlabel("bin k")
    b.set_ylabel("Pfa por bin (× 10⁻³)")
    b.legend(fontsize=7)
    guardar(fig, "pfa")


@figura
def pd():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    d = SIM["pd"]
    for clase, v in d["pd"].items():
        a.plot(d["snr"], v, color=G1, lw=0.7, marker=MARCAS[clase], ms=2.5, mfc="white", label=f"{clase} (modelo)")
    snr = np.linspace(-9, 12, 300)
    a.plot(snr, [C.pd_canal(C.CF.TQ / 256, 10 ** (x / 10)) for x in snr], "k", lw=1.2,
           label="ecuación (gaussiana, 3 bins)")
    if BANCO:
        sen = BANCO["senales"]
        ss = sorted({s["snr"] for s in sen})
        pdf = [np.mean([s["detectada"] for s in sen if s["snr"] == x]) for x in ss]
        n = [sum(1 for s in sen if s["snr"] == x) for x in ss]
        a.plot(ss, pdf, "*", ms=7, color="k", label="FPGA simulada (todas)")
        for x, y, nn in zip(ss, pdf, n):
            a.text(x + 0.25, y - 0.07, f"{nn}", fontsize=7)
    a.set_xlim(-9.5, 21)
    a.set_xlabel("SNR del canal (dB)")
    a.set_ylabel("probabilidad de detección")
    a.legend(fontsize=7, loc="lower right", ncol=2)
    guardar(fig, "pd")


@figura
def rasgos():
    r = SIM["rasgos"]["muestra"]
    y, s = np.array(r["y"]), np.array(r["snr"])
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.6))
    sel = s >= 5
    for c, clase in enumerate(C.CLASES):
        k = sel & (y == c)
        gris = ["k", "0.35", "0.55", "0.75", "0.15"][c]
        kw = dict(ms=2.5, ls="none", marker=MARCAS[clase], mfc="none" if c % 2 else gris, mec=gris, mew=0.6,
                  label=clase)
        a.plot(np.array(r["f2"])[k], np.array(r["f0"])[k], **kw)
        b.plot(np.array(r["f5"])[k], np.array(r["f1"])[k], **kw)
    a.set_xlabel("f2: curtosis, 64·log₂ κ")
    a.set_ylabel("f0: |Σx²|/Σ|x|² (255 = 1)")
    b.set_xlabel("f5: |r₄|, correlación a 4 muestras")
    b.set_ylabel("f1: |Σx⁴|/Σ|x|⁴ (255 = 1)")
    fig.legend(*a.get_legend_handles_labels(), loc="upper center", ncol=5, fontsize=7)
    guardar(fig, "rasgos", rect=(0, 0, 1, 0.92))


@figura
def confusion():
    sen = [s for s in BANCO["senales"] if s["detectada"]]
    n = len(C.CLASES)
    cm = np.zeros((n, n), int)
    for s in sen:
        cm[s["clase"], s["decidida"]] += 1
    fig, (a, b) = plt.subplots(1, 2, figsize=(5.4, 2.4), gridspec_kw={"width_ratios": [1, 1.15]})
    pcm = cm / np.maximum(cm.sum(axis=1, keepdims=True), 1)
    a.imshow(pcm, cmap="Greys", vmin=0, vmax=1.4)
    for i in range(n):
        for j in range(n):
            if cm[i, j]:
                a.text(j, i, str(cm[i, j]), ha="center", va="center", fontsize=7,
                       color="white" if pcm[i, j] > 0.6 else "k")
    a.set_xticks(range(n))
    a.set_xticklabels(C.CLASES, fontsize=7)
    a.set_yticks(range(n))
    a.set_yticklabels(C.CLASES, fontsize=7)
    a.set_xlabel("clase decidida")
    a.set_ylabel("clase verdadera")
    ss = sorted({s["snr"] for s in BANCO["senales"]})
    acf = [np.mean([s["decidida"] == s["clase"] for s in sen if s["snr"] == x]) if any(s["snr"] == x for s in sen)
           else np.nan for x in ss]
    res = json.loads((C.REPO / "hdl" / "60b-radio-cognitiva" / "resultados.json").read_text(encoding="utf-8"))
    sm = [float(k) for k in res["por_snr"]]
    b.plot(sm, [v["entera"] for v in res["por_snr"].values()], "k--", marker="o", ms=2.5, mfc="white",
           label="modelo (1200 bloques)")
    b.plot(ss, acf, "*", ms=7, color="k", label="FPGA simulada")
    b.set_ylim(0, 1.05)
    b.set_xlabel("SNR del canal (dB)")
    b.set_ylabel("aciertos (detectadas)")
    b.legend(fontsize=7, loc="lower right")
    guardar(fig, "confusion", comas=False)


@figura
def recursos():
    e = C.leer("60b-ecp5-85k.json")
    bl = e["bloques"]
    nombres = ["espectrometro", "cfar", "ddc", "rasgos", "red"]
    et = ["espectrómetro\n(28-e10 + 28a)", "CFAR (60a)", "DDC (44a)", "rasgos (60b)", "red (53a)"]
    fig, axs = plt.subplots(1, 3, figsize=(5.4, 2.0), sharey=True)
    for a, rec, tit in zip(axs, ("lut", "dsp", "bram"), ("LUT", "multiplicadores 18 × 18", "BRAM")):
        v = [bl[n][rec] for n in nombres]
        a.barh(range(len(nombres)), v, color=G2, edgecolor="k", lw=0.5)
        for i, x in enumerate(v):
            a.text(x, i, f" {int(x)}", va="center", fontsize=7)
        a.set_title(tit, fontsize=7)
        a.set_xlim(0, max(v) * 1.35 + 1)
        a.invert_yaxis()
    axs[0].set_yticks(range(len(nombres)))
    axs[0].set_yticklabels(et, fontsize=7)
    guardar(fig, "recursos", comas=False)


@figura
def pluto_kria():
    fig, a = plt.subplots(figsize=(5.4, 2.6))
    a.set_xlim(0, 13.5)
    a.set_ylim(0, 6.4)
    a.axis("off")
    caja(a, 0.1, 3.6, 2.9, 2.1, "Pluto (Tx)\nbanda sintética\nde banda.py\npor libiio", gris="0.92")
    flecha(a, 3.0, 4.65, 4.0, 4.65)
    caja(a, 4.0, 4.15, 1.6, 1.0, "atenuador\n≥ 30 dB", gris="0.8")
    flecha(a, 5.6, 4.65, 6.4, 4.65, "cable\nSMA", dy=0.5)
    caja(a, 6.4, 3.6, 2.8, 2.1, "Pluto (Rx)\nAD9363 + Zynq\nLO bajo la banda:\nI = FI real", gris="0.92")
    flecha(a, 9.2, 4.65, 10.1, 4.65, "USB o\nEthernet", dy=0.5)
    caja(a, 10.1, 3.6, 3.3, 2.1, "Kria KV260\nUbuntu + libiio\nbloques de muestras\na la DDR", gris="0.92")
    flecha(a, 11.75, 3.6, 11.75, 2.6, "AXI DMA", dx=0.15, dy=0.0, ha="left")
    caja(a, 8.9, 0.5, 4.5, 2.1, f"lógica del K26: 60b\nradio_cognitiva a {C.f_kria():g} MHz\nmuestras de un búfer\n→ ocupación y clases al ARM",
         gris="0.8")
    caja(a, 0.1, 0.5, 6.6, 2.1, "alternativa sin USB: un ADC rápido\nen el conector de la placa\n(una muestra por ciclo:\nfs = frecuencia de reloj)\n"
         "y la radio en tiempo real", fs=7)
    flecha(a, 6.7, 1.55, 8.9, 1.55)
    guardar(fig, "pluto-kria", comas=False)


# ---------------------------------------------------------------- diagramas de tiempos (trazas reales)
@figura
def ondas_cfar():
    ondas.dibujar("60a-cfar-arranque", PNG / "60-ondas-cfar.png",
                  [("clk", "reloj"), ("ent_val", "bit"), ("ent_k", "bus"), ("ocupado", "bit"), ("det_val", "bit"),
                   ("det_k", "bus"), ("det", "bit")], desde=0, hasta=40, ancho_in=5.4, formato="d")


@figura
def ondas_radio():
    ondas.dibujar("60b-radio-arranque", PNG / "60-ondas-radio.png",
                  [("clk", "reloj"), ("ocu_val", "bit"), ("est", "bus"), ("ddc_rst", "bit"), ("fcw", "bus"),
                   ("y_val", "bit"), ("yi", "bus")], desde=0, hasta=56, ancho_in=5.4, formato="d")


if __name__ == "__main__":
    PNG.mkdir(exist_ok=True)
    for nombre in (sys.argv[1:] or FIG):
        FIG[nombre.replace("-", "_")]()
        print("ok", nombre)
