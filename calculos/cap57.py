"""Cifras del capítulo 57 (hls4ml y HLS para redes): {=cap57.clave}.

Salen de la evidencia que escriben hdl/57a-mlp-hls4ml/hls/genera.py (Vitis HLS 2024.2 y la
simulación en C de hls4ml: evidencia/51-*.json), el banco (evidencia/57a-mlp-hls4ml.json y las
trazas 57a-mlp-*.json), el capítulo 53 (evidencia/53-precision.json y 53a-mlp-mnist.json) y
de NumPy sobre la red en coma flotante (hls/red_float.npz). figuras/51_*.py importan este módulo.

Uso: python calculos/cap57.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
DIS = REPO / "hdl" / "57a-mlp-hls4ml"
EVI = REPO / "evidencia"
F_MHZ = 200                      # reloj pedido a Vitis HLS (periodo de 5 ns)
N0, N1, N2 = 64, 16, 10
N_PROD = N0 * N1 + N1 * N2       # productos de la red 57a


def _j(nombre):
    f = EVI / nombre
    return json.loads(f.read_text()) if f.exists() else {}


RF = _j("57-hls-rf.json")
BITS = _j("57-hls-bits.json")
EXA = _j("57-exactitud.json")
CEN = _j("57-hls-central.json")
M48 = _j("57-hls-mlp48.json")
BANCO = _j("57a-mlp-hls4ml.json")
LAT = _j("trazas/57a-mlp-latencia.json")
SIMEX = _j("trazas/57a-mlp-exactitud.json")
P48 = _j("53-precision.json")
B48 = _j("53a-mlp-mnist.json")
ENT = json.loads((DIS / "hls" / "entrena.json").read_text())


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pct(v, dec=1):
    return coma(100 * v, dec) + " %"


# ---------------------------------------------------------------- la red en coma flotante
def red():
    d = np.load(DIS / "hls" / "red_float.npz")
    return {k: d[k] for k in d.files}


def adelante(d, X=None):
    X = d["Xp"] if X is None else X
    a1 = X @ d["W1"].T + d["b1"]
    h = np.maximum(a1, 0)
    return a1, h, h @ d["W2"].T + d["b2"]


# ---------------------------------------------------------------- dígitos con signo (CSD)
def csd(n):
    """Número de dígitos no nulos de n en la forma canónica con signo (sin dos seguidos)."""
    n, c = abs(int(n)), 0
    while n:
        if n & 1:
            c += 1
            n = n + 1 if (n & 3) == 3 else n - 1
        n >>= 1
    return c


def csd_medio(W):
    """Media de dígitos no nulos sobre todos los enteros de W bits con signo."""
    return float(np.mean([csd(v) for v in range(-(1 << (W - 1)), 1 << (W - 1))]))


def cuantiza(w, W, I=3):
    f = W - I
    return np.clip(np.floor(w * 2.0 ** f + 0.5), -(1 << (W - 1)), (1 << (W - 1)) - 1).astype(np.int64)


def digitos(W, d=None):
    """Suma de dígitos CSD no nulos de todos los pesos de 57a con W bits."""
    d = d or red()
    return int(sum(csd(v) for v in cuantiza(d["W1"], W).ravel()) +
               sum(csd(v) for v in cuantiza(d["W2"], W).ravel()))


W_LUT = (4, 6, 8, 10)            # anchos sin DSP: todo el producto va a LUT


def ajuste_lut():
    """κ de la ecuación LUT ≈ κ·Σd (mínimos cuadrados por el origen, W = 4…10)."""
    D = np.array([digitos(W) for W in W_LUT], float)
    L = np.array([BITS[f"bits-w{W}"]["recursos"]["lut"] for W in W_LUT], float)
    return float((D @ L) / (D @ D)), D, L


# ---------------------------------------------------------------- ceros
def ceros_modelo(W, d=None):
    """Fracción de pesos que se redondean a cero: F(q/2), la función de distribución de |w| en
    coma flotante evaluada en medio escalón. Devuelve (F(q/2), fracción con |w| < 5·10⁻⁶)."""
    d = d or red()
    w = np.abs(np.concatenate([d["W1"].ravel(), d["W2"].ravel()]))
    q = 2.0 ** -(W - 3)
    return float((w < q / 2).mean()), float((w < 5e-6).mean())


def ceros_medidos(W):
    e = EXA["por_bits"][str(W)]
    return (e["ceros_w1"] + e["ceros_w2"]) / N_PROD


# ---------------------------------------------------------------- reutilización
R_RES = (2, 4, 8, 16, 32, 64)
R_LAT = (1, 2, 4, 8, 16, 32, 64)


def rf(est, r):
    return RF[f"rf-{est}-{r}"]


def productos(r):
    return math.ceil(N0 * N1 / r) + math.ceil(N1 * N2 / r)


def ajuste_area(hasta=32):
    """LUT = A0 + A1·N/R con la estrategia Resource (mínimos cuadrados, R = 2…hasta)."""
    rs = [r for r in R_RES if r <= hasta]
    x = np.array([N_PROD / r for r in rs])
    y = np.array([rf("resource", r)["recursos"]["lut"] for r in rs], float)
    A1, A0 = np.polyfit(x, y, 1)
    return float(A0), float(A1)


def c_latencia():
    """c de L = 2R + c (Resource, R ≤ 32): la mediana de L − 2R."""
    return float(np.median([rf("resource", r)["latencia_ciclos"] - 2 * r for r in R_RES if r <= 32]))


# ---------------------------------------------------------------- error de los logits
def error_logits(W, d=None):
    """σ_z de la ecuación del capítulo: pesos redondeados (q_w²/12) y ReLU truncada (media −q_h/2,
    varianza q_h²/12), propagados con la red en coma flotante. Devuelve (rms, σ_Δ, cambios)."""
    d = d or red()
    a1, h, z = adelante(d)
    act = (a1 > 0).astype(float)
    x2 = (d["Xp"] ** 2).sum(1) + 1
    qw, qh = 2.0 ** -(W - 3), 2.0 ** -(W - 4)
    s = act @ (d["W2"] ** 2).T
    var = qw ** 2 / 12 * (s * x2[:, None] + (h ** 2).sum(1)[:, None] + 1) + qh ** 2 / 12 * s
    media = -qh / 2 * (act @ d["W2"].T)
    rms = math.sqrt(float((var + media ** 2).mean()))
    sd = math.sqrt(2 * float(var.mean()))
    zs = np.sort(z, 1)
    m = zs[:, -1] - zs[:, -2]
    cambios = float(sum(0.5 * math.erfc(mi / sd / math.sqrt(2)) for mi in m))
    return rms, sd, cambios


def margenes(d=None):
    d = d or red()
    _, _, z = adelante(d)
    zs = np.sort(z, 1)
    return zs[:, -1] - zs[:, -2]


# ---------------------------------------------------------------- banco
def sint(fam):
    return BANCO.get("sintesis", {}).get(fam, {})


def cifras():
    r = {}
    d = red()
    # la red
    r["n_prod"] = coma(N_PROD)
    r["n_prod1"], r["n_prod2"] = coma(N0 * N1), coma(N1 * N2)
    r["prec_float"] = pct(ENT["prec_float"])
    r["n_entrena"], r["n_prueba"] = coma(ENT["n_entrena"]), coma(ENT["n_prueba"])
    r["epocas"] = str(ENT["epocas"])
    r["seg_entrena"] = coma(ENT["segundos"], 0) + " s"
    r["torch"] = ENT["torch"].split("+")[0]
    r["hls4ml"] = CEN.get("hls4ml", "?")
    r["w1_max"] = coma(float(np.abs(d["W1"]).max()), 2)
    r["w2_max"] = coma(float(np.abs(d["W2"]).max()), 2)
    a1, h, z = adelante(d)
    r["h_max"] = coma(float(h.max()), 1)
    r["a1_max"] = coma(float(np.abs(a1).max()), 1)
    r["a1_holgura"] = coma(10 - math.log2(float(np.abs(a1).max())), 0)
    r["z_max"] = coma(float(np.abs(z).max()), 1)
    # árbol de sumas
    for n, k in ((N0, "1"), (N1, "2"), (784, "48")):
        r[f"arbol{k}"] = str(math.ceil(math.log2(n + 1)))
    l1 = rf("latency", 1)
    r["lat_r1"] = str(l1["latencia_ciclos"])
    r["lat_r1_ns"] = coma(l1["latencia_ciclos"] * 1000 / F_MHZ, 0) + " ns"
    r["lut_r1"] = coma(l1["recursos"]["lut"])
    r["ff_r1"] = coma(l1["recursos"]["ff"])
    r["periodo_r1"] = coma(l1["periodo_estimado_ns"], 2) + " ns"
    capas = l1["capas"]
    lut_fc1 = [v for k, v in capas.items() if "config2" in k][0]["recursos"]["lut"]
    r["lut_r1_fc1"] = coma(lut_fc1)
    r["lut_r1_por_prod"] = coma(lut_fc1 / (N0 * N1), 1)
    # CSD
    for W in (4, 8, 12, 16):
        r[f"csd_medio_{W}"] = coma(csd_medio(W), 2)
        r[f"csd_tercio_{W}"] = coma(W / 3, 2)
    r["csd_57a_8"] = coma(digitos(8) / int((cuantiza(d["W1"], 8) != 0).sum() + (cuantiza(d["W2"], 8) != 0).sum()), 2)
    kap, D, L = ajuste_lut()
    r["kappa"] = coma(kap, 1)
    for W, dd, ll in zip(W_LUT, D, L):
        r[f"digitos_{W}"] = coma(int(dd))
        r[f"lut_w{W}"] = coma(int(ll))
        r[f"lut_pred_w{W}"] = coma(int(round(kap * dd)))
        r[f"lut_err_w{W}"] = pct(kap * dd / ll - 1, 0)
    for W in (12, 16):
        b = BITS[f"bits-w{W}"]["recursos"]
        r[f"lut_w{W}"], r[f"dsp_w{W}"] = coma(b["lut"]), coma(b["dsp"])
    # ceros
    for W in (4, 8, 16):
        r[f"ceros_w{W}"] = pct(ceros_medidos(W), 0)
        r[f"ceros_mod_w{W}"] = pct(ceros_modelo(W)[0], 0)
    _, s = ceros_modelo(8)
    r["ceros_estruct"] = pct(s, 0)
    w = np.abs(np.concatenate([d["W1"].ravel(), d["W2"].ravel()]))
    r["w_mediana"] = coma(float(np.median(w)), 2)
    r["w_p10"] = coma(float(np.percentile(w, 10)), 3)
    r["n_estruct_entradas"] = str(int((np.abs(d["W1"]).max(0) < 5e-6).sum()))
    # reutilización: estrategia Latency
    lats = [rf("latency", x)["recursos"]["lut"] for x in R_LAT]
    r["lat_lut_min"], r["lat_lut_max"] = coma(min(lats)), coma(max(lats))
    r["lat_lut_var"] = pct(1 - min(lats) / max(lats), 0)
    r["lat_ii_64"] = str(rf("latency", 64)["intervalo"])
    r["lat_lat_64"] = str(rf("latency", 64)["latencia_ciclos"])
    # estrategia Resource
    for x in R_RES:
        e = rf("resource", x)
        r[f"res_dsp_{x}"] = coma(e["recursos"]["dsp"])
        r[f"res_lut_{x}"] = coma(e["recursos"]["lut"])
        r[f"res_ff_{x}"] = coma(e["recursos"]["ff"])
        r[f"res_bram_{x}"] = coma(e["recursos"]["bram_18k"])
        r[f"res_lat_{x}"] = str(e["latencia_ciclos"])
        r[f"res_ii_{x}"] = str(e["intervalo"])
        r[f"prod_{x}"] = coma(productos(x))
        r[f"res_at_{x}"] = coma(e["recursos"]["lut"] * e["intervalo"])
    r["dsp_frac"] = coma(np.mean([rf("resource", x)["recursos"]["dsp"] / productos(x) for x in R_RES if x <= 32]), 2)
    A0, A1 = ajuste_area()
    r["A0"], r["A1"] = coma(int(round(A0))), coma(A1, 1)
    r["c_lat"] = coma(int(round(c_latencia())))
    r["r64_suma"] = str(64 + N1)
    r["elige_r_ii"] = str(F_MHZ // 1)       # imágenes a 1 MHz con un reloj de F_MHZ
    r["elige_ciclos"] = str(200 * F_MHZ // 1000)               # 200 ns a 200 MHz
    r["elige_r_lat"] = str(int((200 * F_MHZ // 1000 - c_latencia()) // 2))
    r["seg_rf_min"] = coma(min(v["segundos"] for v in RF.values() if isinstance(v, dict)), 0) + " s"
    r["seg_rf_max"] = coma(max(v["segundos"] for v in RF.values() if isinstance(v, dict)), 0) + " s"
    r["at_ratio"] = coma(rf("resource", 64)["recursos"]["lut"] * rf("resource", 64)["intervalo"] /
                         (rf("resource", 2)["recursos"]["lut"] * 2), 1)
    # precisión
    r["q8"] = "1/32"
    r["rango8"] = "−4 a 3,969"
    for W in (4, 5, 6, 7, 8, 10, 12, 16):
        e = EXA["por_bits"][str(W)]
        r[f"prec_w{W}"] = pct(e["prec"])
        r[f"errz_w{W}"] = coma(e["err_z_rms"], 3)
        r[f"cambios_w{W}"] = str(e["cambia_clase"])
        rms, sd, camb = error_logits(W, d)
        r[f"errz_pred_w{W}"] = coma(rms, 3)
        r[f"cambios_pred_w{W}"] = coma(camb, 1)
    r["dprec_6_8"] = coma(100 * (EXA["por_bits"]["8"]["prec"] - EXA["por_bits"]["6"]["prec"]), 1)
    r["lut_ahorro_6"] = pct(1 - BITS["bits-w6"]["recursos"]["lut"] / BITS["bits-w8"]["recursos"]["lut"], 0)
    r["lat_ii_32"] = str(rf("latency", 32)["intervalo"])
    r["iguales_hls4ml"] = coma(EXA["por_bits"]["8"]["iguales_hls4ml"])
    r["exa_ws"] = ", ".join(str(W) for W in (4, 6, 8, 12))
    m = margenes(d)
    r["margen_med"] = coma(float(np.median(m)), 1)
    r["margen_p5"] = coma(float(np.percentile(m, 5)), 2)
    r["z_rango"] = coma(float(z.max() - z.min()), 0)
    n_var = len(list(EVI.glob("57-hls-57-e*.json")))
    r["n_rf_sintesis"] = str(sum(isinstance(v, dict) for v in RF.values())
                             + sum(isinstance(v, dict) for v in BITS.values()) + 1 + 2 + n_var)
    # el diseño central (Resource, R = 8, W = 8)
    r["cen_lat"] = str(CEN["latencia_ciclos"])
    r["cen_lat_peor"] = str(CEN["latencia_peor"])
    r["cen_ii"] = str(CEN["intervalo"])
    r["cen_lut"] = coma(CEN["recursos"]["lut"])
    r["cen_ff"] = coma(CEN["recursos"]["ff"])
    r["cen_dsp"] = coma(CEN["recursos"]["dsp"])
    r["cen_bram"] = coma(CEN["recursos"]["bram_18k"])
    r["cen_periodo"] = coma(CEN["periodo_estimado_ns"], 2) + " ns"
    r["cen_seg"] = coma(CEN["segundos"], 0) + " s"
    r["cen_n_rtl"] = str(len([f for f in CEN["rtl"] if f.endswith(".v")]))
    r["cen_lat_ns"] = coma(CEN["latencia_ciclos"] * 1000 / F_MHZ, 0) + " ns"
    r["cen_caudal"] = coma(F_MHZ / CEN["intervalo"], 0) + " millones de imágenes por segundo"
    r["sim_lat"] = str(LAT.get("latencia_inicio", "?"))
    r["sim_lat_listo"] = str(LAT.get("latencia", "?"))
    r["sim_ii"] = str(LAT.get("intervalo", "?"))
    r["sim_aciertos"] = str(SIMEX.get("aciertos", "?"))
    r["sim_prec"] = pct(SIMEX.get("prec", 0))
    # banco (yosys, nextpnr y Vivado)
    k = sint("kria")
    if k:
        rr = k["recursos"]
        r["kria_lut"], r["kria_ff"] = coma(rr["lut"]), coma(rr["ff"])
        r["kria_dsp"], r["kria_bram"] = coma(int(rr["dsp"])), coma(int(rr["bram"]))
        r["kria_fmax"] = coma(k["fmax_mhz"], 0) + " MHz" if k.get("fmax_mhz") else "?"
        r["kria_wns"] = coma(k["wns_ns"], 2) + " ns" if isinstance(k.get("wns_ns"), (int, float)) else "?"
        r["kria_mhz"] = coma(k.get("objetivo_mhz", 0)) + " MHz"
    x = sint("xilinx")
    if x:
        r["yosys_xil_dsp"], r["yosys_xil_bram"] = coma(x["recursos"]["dsp"]), coma(x["recursos"]["bram"])
        r["yosys_xil_lut"] = coma(x["recursos"]["lut"])
    e5 = sint("ecp5")
    if e5:
        r["ecp5_lut"] = coma(e5["recursos"]["lut"])
        r["ecp5_dsp"] = coma(e5["recursos"]["dsp"])
        r["ecp5_bram"] = coma(e5["recursos"]["bram"])
        if e5.get("fmax_mhz"):
            r["ecp5_fmax"] = coma(e5["fmax_mhz"], 0) + " MHz"
    # la red de 53a con hls4ml frente a su RTL a mano
    for rr_ in (3136, 784):
        e = M48[f"mlp48-rf{rr_}"]
        r[f"m48_lat_{rr_}"] = coma(e["latencia_ciclos"])
        r[f"m48_ii_{rr_}"] = coma(e["intervalo"])
        for kk in ("lut", "ff", "dsp", "bram_18k"):
            r[f"m48_{kk}_{rr_}"] = coma(e["recursos"][kk])
        r[f"m48_prod_{rr_}"] = str(784 * 32 // rr_)
    r["m48_productos"] = coma(784 * 32)
    r["m48_iguales"] = coma(M48.get("iguales_53a", 0))
    r["m48_comparadas"] = coma(M48.get("comparadas_53a", 0))
    r["m48_S1"] = str(M48["S1"])
    r["m48_seg"] = coma(M48["mlp48-rf3136"]["segundos"], 0) + " s"
    if P48:
        c48 = P48["ciclos_por_imagen"][0]
        r["h48_ciclos"] = coma(c48)
        r["m48_lat_rel"] = pct(M48["mlp48-rf3136"]["latencia_ciclos"] / c48 - 1, 0)
        r["m48_ii_rel"] = pct(1 - M48["mlp48-rf3136"]["intervalo"] / c48, 0)
    k48 = B48.get("sintesis", {}).get("kria", {})
    for kk in ("lut", "ff", "dsp", "bram"):          # Vivado rutado de 53a, cuando exista
        r[f"h48_{kk}"] = coma(int(k48["recursos"][kk])) if k48 else "sin dato aún"
    r.update(ejercicios(d))
    return r


def Q(x):
    return 0.5 * math.erfc(x / math.sqrt(2))


def ejercicios(d):
    r = {}
    # 1: un nivel de sumador 0,4 ns, un producto por constante 1,2 ns, ciclo de 5 ns
    for n, k in ((64, "64"), (784, "784")):
        D = math.ceil(math.log2(n + 1))
        r[f"ej1_D{k}"] = str(D)
        r[f"ej1_t{k}"] = coma(1.2 + 0.4 * D, 1) + " ns"
    r["ej1_t2"] = coma(2 * (1.2 + 0.4 * math.ceil(math.log2(65))), 1) + " ns"
    # 2: dígitos CSD
    for v in (7, 11, 23, -13, 22):
        r[f"ej2_d{v}".replace("-", "m")] = str(csd(v))
    r["ej2_sum22"] = str(csd(22) - 1)
    # 3: el término fijo iguala al variable en R = A1·N/A0
    A0, A1 = ajuste_area()
    r["ej3_r"] = coma(A1 * N_PROD / A0, 1)
    # 4: acumuladores
    r["ej4_bits_a"] = "20"
    r["ej4_I_b"] = str(8 - 4 + math.ceil(math.log2(785)))
    r["ej4_bits_b"] = str(8 - 4 + math.ceil(math.log2(785)) + 12)
    r["ej4_max"] = coma(64 * 31 / 16 * 4 + 4, 0)
    # 6: red 32-32-8, R = 8, 250 MHz, c = 5
    m6 = math.ceil(32 * 32 / 8) + math.ceil(32 * 8 / 8)
    r["ej6_m"], r["ej6_dsp"] = str(m6), str(m6 // 2)
    r["ej6_lat"] = str(2 * 8 + 5)
    r["ej6_lat_ns"] = coma((2 * 8 + 5) / 250e6 * 1e9, 0) + " ns"
    r["ej6_caudal"] = coma(250 / 8, 2) + " millones por segundo"
    # 7: Laplace de media 0,3
    for W in (4, 6, 8):
        q = 2.0 ** -(W - 3)
        f0 = 1 - math.exp(-q / (2 * 0.3))
        sd = 1000 * (1 - f0) * W / 3
        r[f"ej7_f{W}"] = pct(f0, 1)
        r[f"ej7_d{W}"] = coma(int(round(sd)))
        r[f"ej7_l{W}"] = coma(int(round(18 * sd)))
    # 8: márgenes
    sdel = math.sqrt(2) * 0.6
    r["ej8_sd"] = coma(sdel, 3)
    tot = sum(Q(m / sdel) for m in (0.1, 0.5, 1.0)) + 447 * Q(4 / sdel)
    for m in (0.1, 0.5, 1.0):
        r[f"ej8_q{str(m).replace('.', '')}"] = coma(Q(m / sdel), 3)
    r["ej8_resto"] = coma(447 * Q(4 / sdel), 4)
    r["ej8_total"] = coma(tot, 2)
    for W in range(6, 16):
        s2 = sdel * 2.0 ** -(W - 6)
        if sum(Q(m / s2) for m in (0.1, 0.5, 1.0)) + 447 * Q(4 / s2) < 0.1:
            r["ej8_W"] = str(W)
            r["ej8_tot_W"] = coma(sum(Q(m / s2) for m in (0.1, 0.5, 1.0)), 3)
            break
    # 9 y 10: los diseños de soluciones/
    e9, e10 = _j("57-hls-57-e9-rf64.json"), _j("57-hls-57-e10-w6.json")
    r["ej9_rmin"] = coma(N_PROD / 28, 1)
    r["ej9_prod32"], r["ej9_prod64"] = str(productos(32)), str(productos(64))
    if e9:
        r["ej9_lat"], r["ej9_ii"] = str(e9["latencia_ciclos"]), str(e9["intervalo"])
        r["ej9_lat_pred"] = str(2 * 64 + int(round(c_latencia())))
        r["ej9_lut"], r["ej9_dsp"] = coma(e9["recursos"]["lut"]), coma(e9["recursos"]["dsp"])
    b9 = _j("57-e9-rf64.json").get("sintesis", {})
    if b9.get("ecp5"):
        rr = b9["ecp5"]["recursos"]
        r["ej9_ecp5"] = f"{coma(rr['lut'])} LUT, {coma(rr['dsp'])} DSP y {coma(rr['bram'])} BRAM"
        r["ej9_ecp5_fmax"] = coma(b9["ecp5"].get("fmax_mhz", 0), 0) + " MHz"
    l9 = _j("trazas/57-e9-rf64-latencia.json")
    r["ej9_ii_sim"] = str(l9.get("intervalo", "?"))
    r["ej9_lat_sim"] = str(l9.get("latencia_inicio", "?"))
    if e10:
        r["ej10_lut"], r["ej10_dsp"] = coma(e10["recursos"]["lut"]), coma(e10["recursos"]["dsp"])
        r["ej10_bram"] = coma(e10["recursos"]["bram_18k"])
    ex10 = _j("trazas/57-e10-w6-exactitud.json")
    r["ej10_aciertos"] = str(ex10.get("aciertos", "?"))
    r["ej10_prec"] = pct(ex10.get("prec", 0))
    # 11
    r["ej11_lut32"] = coma(rf("latency", 32)["recursos"]["lut"])
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
