"""Cifras del capítulo 56 (Redes binarias y cuantificadas): {=cap56.clave}.

Todo sale de aquí: de las redes binarias entrenadas por hdl/56a-bnn/entrena.py (resultados.json,
red_float.npz y rtl/), de la red de 8 bits del capítulo 53 (hdl/53a-mlp-mnist/resultados.json),
de MNIST (el lector de 53a), de la exportación de Brevitas (hdl/56a-bnn/brevitas/resultado.json),
de las medidas de yosys (evidencia/56-medidas.json, de calculos/cap56_medidas.py) y de la
evidencia del banco. Las funciones las usan también figuras/56_graficas.py y 56_figuras.py.

Uso: python calculos/cap56.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
DIS = REPO / "hdl" / "56a-bnn"
D48 = REPO / "hdl" / "53a-mlp-mnist"
EV = REPO / "evidencia"


def _carga(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


BNN = _carga("modelo_56a", DIS / "modelo.py")
MNIST = _carga("mnist_53a", D48 / "mnist.py")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 and float(s.replace(",", ".").replace(" ", "")) != 0 else "") + s


def pct(v, dec=2):
    return coma(100 * v, dec) + " %"


def puntos(v, dec=2):
    return coma(100 * v, dec) + " puntos"


# ---------------------------------------------------------------- datos
@lru_cache(None)
def res():
    return json.loads((DIS / "resultados.json").read_text())


@lru_cache(None)
def res48():
    return json.loads((D48 / "resultados.json").read_text())


@lru_cache(None)
def flotante():
    return dict(np.load(DIS / "red_float.npz"))


@lru_cache(None)
def prueba():
    X, y = MNIST.cargar("test")
    return X, y.astype(np.int64)


@lru_cache(None)
def red():
    """(W1, T, W2) de rtl/."""
    return BNN.cargar()


def evidencia(nombre):
    f = EV / f"{nombre}.json"
    return json.loads(f.read_text()) if f.exists() else {}


def medidas():
    return json.loads((EV / "56-medidas.json").read_text())


def brevitas():
    f = DIS / "brevitas" / "resultado.json"
    return json.loads(f.read_text()) if f.exists() else {}


# ---------------------------------------------------------------- teoría
def preactivaciones(j=None):
    """a = 2·pc − n de la capa 1 de la red de rtl/ en las imágenes de prueba (sin negar filas)."""
    F = flotante()
    n1 = BNN.N1
    Wb = np.where(F[f"W1_{n1}"] >= 0, 1, -1)
    X, _ = prueba()
    x = np.where(X >= 128, 1, -1)
    a = x @ Wb.T
    return a if j is None else a[:, j]


def bn(j):
    F = flotante()
    n1 = BNN.N1
    return (float(F[f"g_{n1}"][j]), float(F[f"be_{n1}"][j]), float(F[f"mu_{n1}"][j]),
            float(F[f"sd_{n1}"][j]))


def tau(j):
    g, b, mu, sd = bn(j)
    return mu - b * sd / g


def neurona_ejemplo():
    """La neurona con γ > 0 cuya τ queda más cerca de la mediana de las τ (una típica)."""
    F = flotante()
    g = F[f"g_{BNN.N1}"]
    t = np.array([tau(j) for j in range(BNN.N1)])
    cand = [j for j in range(BNN.N1) if g[j] > 0]
    med = np.median(t[cand])
    return min(cand, key=lambda j: abs(t[j] - med))


def neurona_negativa():
    g = flotante()[f"g_{BNN.N1}"]
    neg = [j for j in range(BNN.N1) if g[j] < 0]
    return min(neg, key=lambda j: g[j]) if neg else None      # la de γ más negativa


def arbol(n):
    """Celdas de sumador de 1 bit del árbol de popcount de n = 2^L bits: Σ (n/2^l)·l = 2n − L − 2."""
    L = int(round(math.log2(n)))
    return sum((n >> l) * l for l in range(1, L + 1))


def ciclos_53a(p=8):
    """Ciclos de cálculo de 53a según su estructura: ⌈32/P⌉ pasadas de 784, ⌈10/P⌉ de 32 y el argmax."""
    return -(-32 // p) * 784 + -(-10 // p) * 32 + 10


def memoria(n1, bits, n0=784, n2=10):
    return bits * (n0 * n1 + n1 * n2)


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    R, R48 = res(), res48()
    redes = R["redes"]
    # precisión: 48 (8 a 2 bits, 784-32-10) y binarias (784-N1-10)
    r["prec_float48"] = pct(R48["prec_float"])
    for b in ("8", "6", "5", "4", "3", "2"):
        r[f"ptq{b}"] = pct(R48["ptq"][b])
        r[f"qat{b}"] = pct(R48["qat"][b])
    for n1, d in redes.items():
        r[f"bnn{n1}"] = pct(d["prec"])
        r[f"segundos{n1}"] = coma(d["segundos"], 0) + " s"
        r[f"gneg{n1}"] = str(d["gamma_neg"])
        r[f"cambios_ini{n1}"] = pct(d["curva"][0]["cambios_w1"], 1)
        r[f"cambios_fin{n1}"] = pct(d["curva"][-1]["cambios_w1"], 1)
        r[f"perdida8_{n1}"] = puntos(R48["ptq"]["8"] - d["prec"])
        r[f"mem{n1}"] = coma(memoria(int(n1), 1) / 8192, 1) + " KiB"
    n1 = str(BNN.N1)
    r["n1"] = n1
    r["h_iguales"] = pct(redes[n1]["h_iguales"], 0)
    r["epocas"] = str(R["epocas"])
    r["lote"] = str(R["lote"])
    r["eta"] = coma(R["eta"], 3)
    r["perdida4_128"] = puntos(R48["ptq"]["4"] - redes[n1]["prec"])
    r["perdidaq4_128"] = puntos(R48["qat"]["4"] - redes[n1]["prec"])
    r["mem48_8"] = coma(memoria(32, 8) / 8192, 1) + " KiB"
    r["mem48_4"] = coma(memoria(32, 4) / 8192, 1) + " KiB"
    r["mem_bits128"] = coma(memoria(BNN.N1, 1))
    r["mem_bits48"] = coma(memoria(32, 8))
    r["ratio_mem"] = coma(memoria(32, 8) / memoria(BNN.N1, 1), 2)
    r["ratio_mem32"] = coma(memoria(32, 8) / memoria(32, 1), 0)

    # preactivaciones y BN de una neurona de ejemplo
    a = preactivaciones()
    r["n0"] = "784"
    r["a_sd_med"] = coma(float(np.median(a.std(0))), 1)
    r["a_sd_bin"] = coma(math.sqrt(784), 0)
    r["a_media_min"] = coma(float(a.mean(0).min()), 0)
    r["a_media_max"] = coma(float(a.mean(0).max()), 0)
    j = neurona_ejemplo()
    g, b, mu, sd = bn(j)
    W1, T, W2 = red()
    r["j"] = str(j)
    r["j_g"], r["j_b"], r["j_mu"], r["j_sd"] = coma(g, 3), coma(b, 3), coma(mu, 1), coma(sd, 1)
    r["j_tau"] = coma(tau(j), 2)
    r["j_T"] = str(int(T[j]))
    r["T_min"], r["T_max"] = str(int(T.min())), str(int(T.max()))
    r["T_med"] = coma(float(np.median(T)), 0)
    jn = neurona_negativa()
    if jn is not None:
        g, b, mu, sd = bn(jn)
        r["jn"] = str(jn)
        r["jn_g"], r["jn_tau"], r["jn_T"] = coma(g, 3), coma(tau(jn), 2), str(int(T[jn]))
    # comprobación: la red de rtl/ en las 10 000 imágenes
    X, y = prueba()
    clase = BNN.red(X, W1, T, W2)[0]
    r["prec_rtl"] = pct(float(np.mean(clase == y)))
    # coste: árbol y medidas de yosys
    for n in (8, 16, 64, 1024):
        r[f"arbol{n}"] = coma(arbol(n))
    M = medidas()
    for fam in ("ice40", "ecp5", "xilinx"):
        for n in (16, 64, 512):
            r[f"pc_{fam}_{n}"] = coma(M["popcount_arbol"][fam][str(n)]["lut"])
            r[f"pcb_{fam}_{n}"] = coma(M["popcount_bucle"][fam][str(n)]["lut"])
            r[f"pca_{fam}_{n}"] = coma(M["popcount_arbol"][fam][str(n)]["acarreo"])
        r[f"pc_{fam}_por_bit"] = coma(M["popcount_arbol"][fam]["512"]["lut"] / 512, 2)
        m16 = M["mac8"][fam]["16"]
        r[f"mac8_{fam}_16"] = coma(m16["lut"])
        r[f"mac8_{fam}_por_termino"] = coma(m16["lut"] / 16, 0)
        r[f"xnor_{fam}_por_termino"] = coma(M["popcount_arbol"][fam]["16"]["lut"] / 16, 2)
        r[f"ratio_mac_{fam}"] = coma(m16["lut"] / M["popcount_arbol"][fam]["16"]["lut"], 0)
    # ciclos y caudal
    c50 = BNN.ciclos()
    r["ciclos50"] = coma(c50)
    r["ciclos48"] = coma(ciclos_53a())
    r["ratio_ciclos"] = coma(ciclos_53a() / c50, 1)
    r["bits_ciclo"] = str(BNN.S * BNN.P)
    r["S"], r["P"] = str(BNN.S), str(BNN.P)
    r["pasadas1"], r["trozos1"] = str(BNN.Q1), str(BNN.C1)
    r["palabras_w"] = str(BNN.Q1 * BNN.C1 + BNN.Q2 * BNN.C2)
    r["bits_w"] = coma((BNN.Q1 * BNN.C1 + BNN.Q2 * BNN.C2) * BNN.P * BNN.S)
    r["bram_ice40"] = str((BNN.P * BNN.S // 16) * -(-(BNN.Q1 * BNN.C1 + BNN.Q2 * BNN.C2) // 256))
    r["lat_25"] = coma(c50 / 25e6 * 1e6, 0) + " µs"
    # ejercicios
    n = 784
    g5, b5, mu5, sd5 = 0.8, -0.3, 20.0, 25.0
    t5 = mu5 - b5 * sd5 / g5
    T5 = math.ceil((n + t5) / 2)
    t5n = mu5 - b5 * sd5 / (-g5)
    T5n = math.ceil((n - t5n) / 2)
    r["e5_tau"], r["e5_T"] = coma(t5, 3), str(T5)
    r["e5_taun"], r["e5_Tn"] = coma(t5n, 3), str(T5n)
    r["e5_a"] = str(2 * 410 - n)
    r["e5_y"] = coma(g5 * (2 * 410 - n - mu5) / sd5 + b5, 3)
    r["e5_yn"] = coma(-g5 * (2 * 410 - n - mu5) / sd5 + b5, 3)
    r["e5_pcn"] = str(n - 410)
    for clave, (n1, b) in {"48": (32, 8), "128": (128, 1), "256": (256, 1)}.items():
        bits = memoria(n1, b)
        pal = -(-bits // 128)
        r[f"e6_bits{clave}"] = coma(bits)
        r[f"e6_pal{clave}"] = coma(pal)
        r[f"e6_dp{clave}"] = str(8 * -(-pal // 1024))
        r[f"e6_sb{clave}"] = str(8 * -(-pal // 256))
    for s_, p_ in ((16, 8), (16, 16), (8, 16)):
        t = BNN.ciclos(p=p_, s=s_)
        r[f"e7_T_{s_}_{p_}"] = coma(t)
        r[f"e7_b_{s_}_{p_}"] = str(s_ * p_)
        r[f"e7_img_{s_}_{p_}"] = coma(int(round(250e6 / (t + 98), -2)))
    r["e8_c16"], r["e8_c64"] = coma(8 * arbol(16)), coma(2 * arbol(64))
    r["e8_cont8"], r["e8_cont2"] = coma(8 * 10), coma(2 * 10)
    r["e8_tot16"], r["e8_tot64"] = coma(8 * arbol(16) + 80), coma(2 * arbol(64) + 20)
    r["e11_pasos5"], r["e11_pasos1"] = coma(int(5 / 0.005)), coma(int(1 / 0.005))
    r["e11_lotes"] = coma(R["n_entrena"] // R["lote"])
    r["e11_ep5"] = coma(5 / 0.005 / (R["n_entrena"] // R["lote"]), 2)
    r["e11_ep1"] = coma(1 / 0.005 / (R["n_entrena"] // R["lote"]), 2)
    for nombre in ("56-e9-popcount-seg", "56-e10-neurona-gamma"):
        s_ = evidencia(nombre).get("sintesis", {})
        for fam, d in s_.items():
            for rec, v in d.get("recursos", {}).items():
                r[f"{rec}_{nombre[3:6].strip('-')}_{fam}"] = coma(v)
            if d.get("fmax_mhz"):
                r[f"fmax_{nombre[3:6].strip('-')}_{fam}"] = coma(d["fmax_mhz"], 0) + " MHz"
    # síntesis
    for nombre, clave in (("56a-bnn", "a"), ("53a-mlp-mnist", "m")):
        s = evidencia(nombre).get("sintesis", {})
        for fam, d in s.items():
            for rec, v in d.get("recursos", {}).items():
                r[f"{rec}_{clave}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if d.get("fmax_mhz"):
                r[f"fmax_{clave}_{fam}"] = coma(d["fmax_mhz"], 0) + " MHz"
            if "wns_ns" in d:
                r[f"wns_{clave}_kria"] = coma(d["wns_ns"], 2) + " ns"
                r[f"objetivo_{clave}_kria"] = coma(d["objetivo_mhz"]) + " MHz"
                if d.get("objetivo_mhz") and d["wns_ns"] is not None:
                    f_k = 1000 / (1000 / d["objetivo_mhz"] - d["wns_ns"])
                    r[f"fk_{clave}"] = coma(f_k, 0) + " MHz"
    for k in ("lut_m_ecp5", "bram_m_ecp5", "dsp_m_ecp5", "ff_m_ecp5", "lut_m_kria", "bram_m_kria",
              "dsp_m_kria"):
        r.setdefault(k, "pendiente (banco de 53a)")
    s50 = evidencia("56a-bnn").get("sintesis", {})
    if "ecp5" in s50 and s50["ecp5"].get("fmax_mhz"):
        f = s50["ecp5"]["fmax_mhz"] * 1e6
        r["img_s_ecp5"] = coma(int(round(f / (c50 + 98), -3)))
        r["lat_us_ecp5"] = coma((c50 + 98) / f * 1e6, 1) + " µs"
    if "kria" in s50 and "objetivo_mhz" in s50["kria"]:
        f = s50["kria"]["objetivo_mhz"] * 1e6
        r["img_s_kria"] = coma(int(round(f / (c50 + 98), -3)))
        r["lat_us_kria"] = coma((c50 + 98) / f * 1e6, 2) + " µs"
    # Brevitas
    B = brevitas()
    if B:
        r["brevitas_v"] = B["versiones"]["brevitas"]
        r["torch_v"] = B["versiones"]["torch"].split("+")[0]
        r["qonnx_v"] = B["versiones"]["qonnx"]
        r["brevitas_coinciden"] = coma(B["coinciden_brevitas_modelo"])
        r["brevitas_n"] = coma(B["n_prueba"])
        r["qonnx_coinciden"] = coma(B["coinciden_qonnx_modelo"])
        r["qonnx_n"] = coma(B["n_qonnx"])
        r["qonnx_kib"] = coma(B["bytes_onnx"] / 1024, 0) + " KiB"
        r["qonnx_nodos"] = ", ".join(sorted(set(B["nodos_qonnx"])))
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
