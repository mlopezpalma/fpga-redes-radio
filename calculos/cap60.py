"""Cifras del capítulo 60 (proyecto final: radio cognitiva): {=cap60.clave}.

Salen de los modelos de hdl/60a-cfar y hdl/60b-radio-cognitiva, de las simulaciones de calculos/cap60_sim.py
(evidencia/60-sim.json), de la evidencia del banco (evidencia/60a-cfar.json, 60b-radio-cognitiva.json, la
ECP5 85K de evidencia/60b-ecp5-85k.json y las trazas 60a-cfar-pfa.json y 60b-banco.json, que escribe el
banco de la cadena en la FPGA simulada) y de NumPy y SciPy. Las figuras importan sus funciones.
Uso: python calculos/cap60.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from math import comb
from pathlib import Path

import numpy as np
from scipy import special

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EV = REPO / "evidencia"


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


CF = _modelo("hdl/60a-cfar", "modelo_60a")
FFT = _modelo("hdl/28a-fft", "modelo_28a")
CLASES = ["AM", "FM", "QPSK", "OFDM", "LoRa"]
D, DESC, LB = 32, 16, 256       # los de hdl/60b-radio-cognitiva/modelo.py
K = 2 * CF.H * CF.M             # grados de la suma de referencia, en unidades de Gamma(1)


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def cient(v, dec=1):
    """3,2 · 10⁻⁴."""
    if v == 0:
        return "0"
    e = math.floor(math.log10(abs(v)))
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    m = v / 10 ** e
    return (coma(m, dec) + " · 10" + str(e).translate(sup)) if e not in (0, 1, 2) else coma(v, dec)


def pc(v, dec=0):
    return coma(100 * v, dec) + " %"


def db(v, dec=1):
    return coma(v, dec) + " dB"


def leer(nombre):
    f = EV / nombre
    return json.loads(f.read_text(encoding="utf-8")) if f.exists() else None


# ---------------------------------------------------------------- teoría
def pfa_cfar(t, m=CF.M, nr=2 * CF.H):
    """La suma de modelo.pfa de 60a, escrita como la beta incompleta: Y/(Y + Z) ~ Beta(m, nr·m), así que
    Pfa = P(Y > tZ) = I_{1/(1+t)}(nr·m, m). Igual que la suma y estable para nr·m grande."""
    return float(special.betainc(nr * m, m, 1 / (1 + t)))


def umbral(objetivo, m=CF.M, nr=2 * CF.H):
    a, b = 0.0, 50.0
    for _ in range(200):
        c = (a + b) / 2
        a, b = (c, b) if pfa_cfar(c, m, nr) > objetivo else (a, c)
    return (a + b) / 2


def pd_gauss(t, s, m=CF.M, nr=2 * CF.H):
    """Pd de un bin con señal gaussiana de s veces el ruido: la Pfa con t/(1 + s)."""
    return pfa_cfar(t / (1 + s), m, nr)


def pfa_fijo(g, m=CF.M):
    """P(Y > g·θ) de una Gamma(m, θ): el umbral fijo con el ruido conocido."""
    return math.exp(-g) * sum(g ** i / math.factorial(i) for i in range(m))


def g_fijo(objetivo, m=CF.M):
    a, b = 0.0, 200.0
    for _ in range(200):
        c = (a + b) / 2
        a, b = (c, b) if pfa_fijo(c, m) > objetivo else (a, c)
    return (a + b) / 2


def alfa_cfar(objetivo, m=CF.M, nr=2 * CF.H):
    """Umbral del CFAR en unidades del ruido medio de un bin y una trama: t·(suma media de Z) = t·nr·m."""
    return umbral(objetivo, m, nr) * nr * m


def pd_canal(t, snr_c, bins=3, m=CF.M):
    """Canal = O de `bins` bins; la potencia de la señal, repartida por igual en ellos (SNR_bin = 4·SNR_c/bins)."""
    s = 4 * snr_c / bins
    return 1 - (1 - pd_gauss(t, s, m)) ** bins


def curtosis_ruido(kappa_s, snr):
    """κ de s + w con w gaussiano complejo: (κ_s·S² + 4·S·N + 2·N²)/(S + N)², con N = 1."""
    return (kappa_s * snr ** 2 + 4 * snr + 2) / (snr + 1) ** 2


def modulo_err(theta):
    """Error relativo de máx + 3/8·mín frente a |(cos θ, sen θ)|."""
    c, s = np.abs(np.cos(theta)), np.abs(np.sin(theta))
    return np.maximum(c, s) + 0.375 * np.minimum(c, s) - 1


def mitchell_err(m):
    return np.log2(1 + m) - m


def f_kria():
    """Reloj de 60b en el K26 (MHz): el objetivo de Vivado si cumple; si no, su estimación."""
    k = (leer("60b-radio-cognitiva.json") or {}).get("sintesis", {}).get("kria", {})
    if not k:
        return 200.0
    return float(k["objetivo_mhz"]) if k["cumple"] else math.floor(k["fmax_mhz"])


def ciclos_det():
    """Ciclos desde barre hasta la máscara: 2^L·N muestras, latencia de la FFT, 2 etapas del espectrómetro,
    el barrido del CFAR, sus 5 etapas y el registro del control."""
    n = 128
    return (1 << 3) * n - 1 + FFT.latencia(n) + 2 + CF.ciclos_barrido() + 5 + 1


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    t = CF.TQ / (1 << CF.FT)
    r["tq"] = coma(CF.TQ)
    r["t"] = coma(t, 3)
    r["k"] = coma(K)
    r["pfa_teo"] = cient(pfa_cfar(t))
    r["pfa_canal_teo"] = cient(1 - (1 - pfa_cfar(t)) ** 3)
    r["t_1e3"] = coma(umbral(1e-3), 3)
    assert abs(pfa_cfar(t) - CF.pfa(t)) < 1e-12           # la suma de 60a y la beta incompleta coinciden
    r["alfa_cfar"] = coma(alfa_cfar(1e-3), 1)
    r["g_fijo"] = coma(g_fijo(1e-3), 1)
    r["perdida_cfar"] = db(10 * math.log10(alfa_cfar(1e-3) / g_fijo(1e-3)), 2)
    r["alfa_cfar_m1"] = coma(alfa_cfar(1e-3, 1), 1)
    r["g_fijo_m1"] = coma(g_fijo(1e-3, 1), 2)
    r["perdida_cfar_m1"] = db(10 * math.log10(alfa_cfar(1e-3, 1) / g_fijo(1e-3, 1)), 2)
    g = g_fijo(1e-3)
    for e in (0.5, 1.0, 2.0):
        r[f"pfa_fijo_{str(e).replace('.', '')}"] = cient(pfa_fijo(g / 10 ** (e / 10)))
    r["fijo_veces_1"] = coma(pfa_fijo(g / 10 ** 0.1) / 1e-3, 0)
    r["pd_s1"] = pc(pd_gauss(t, 1.0))
    s50 = next(s for s in np.arange(0, 10, 0.001) if pd_gauss(t, s) >= 0.5)
    r["s_pd50"] = db(10 * math.log10(s50))
    s50c = next(s for s in np.arange(0.01, 10, 0.001) if pd_canal(t, s) >= 0.5)
    r["snr_pd50_canal"] = db(10 * math.log10(s50c))
    s90c = next(s for s in np.arange(0.01, 10, 0.001) if pd_canal(t, s) >= 0.9)
    r["snr_pd90_canal"] = db(10 * math.log10(s90c))
    # rasgos con ruido
    for snr_db in (0, 10):
        s = 10 ** (snr_db / 10)
        r[f"f0_am_{snr_db}"] = coma(s / (1 + s), 2)
        r[f"kappa_fm_{snr_db}"] = coma(curtosis_ruido(1, s), 2)
    th = np.linspace(0, np.pi / 2, 100001)
    e = modulo_err(th)
    r["mod_err_max"] = pc(e.max(), 1)
    r["mod_err_min"] = pc(e.min(), 1)
    mm = np.linspace(0, 1, 100001)
    r["mitchell_max"] = coma(mitchell_err(mm).max(), 3)
    r["mitchell_m"] = coma(1 / math.log(2) - 1, 3)
    # tiempos
    r["ciclos_det_teo"] = coma(ciclos_det())
    r["ciclos_barrido_cfar"] = coma(CF.ciclos_barrido())
    r["lat_fft"] = coma(FFT.latencia(128))
    r["muestras_canal"] = coma(D * (DESC + LB))
    r["fb_relativa"] = "1/32"
    r["muestras_det"] = coma((1 << 3) * 128)
    r["desv_m8"] = coma(1 / math.sqrt(CF.M), 2)
    r["hueco_esp"] = coma((CF.M - 1) * 128)              # entre el último bin de un espectro y el primero del otro
    r["ff_acc"] = coma(15 * 48)
    r["ciclos_log"] = coma(3 + 48)
    r["ciclos_logs"] = coma(10 * (3 + 48))
    k26 = leer("60b-k26.json")
    if k26:
        r["dsp_k26"] = coma(int(k26["dsp_disponibles"]))
    # ejercicios
    p87, p69 = pfa_cfar(87 / 256), pfa_cfar(69 / 256)
    r["ej5_p87"], r["ej5_p69"] = cient(p87), cient(p69)
    r["ej5_c87"], r["ej5_c69"] = cient(1 - (1 - p87) ** 3), cient(1 - (1 - p69) ** 3)
    r["ej5_hora"] = coma(1000 * 15 * 3600 * (1 - (1 - p87) ** 3), 0)
    sk = 1 + math.sqrt(2)                                  # (S² + 4S + 2)/(S + 1)² = 1,5
    r["ej7_s15"] = coma(sk, 3)
    r["ej7_s15_db"] = db(10 * math.log10(sk), 2)
    for snr_db in (0, 10):
        sl = 10 ** (snr_db / 10)
        r[f"ej7_f0_{snr_db}"] = coma(255 + 32 * math.log2(sl / (1 + sl)), 0)
        r[f"ej7_f2_{snr_db}"] = coma(64 * math.log2(curtosis_ruido(1, sl)), 0)
    nb = 256
    for orden, nom in ((2, "c2"), (4, "c4")):
        g = lambda df: abs(np.sin(orden * np.pi * df * nb) / (nb * np.sin(orden * np.pi * df)))
        df = next(x for x in np.arange(1e-6, 0.01, 1e-6) if g(x) <= 0.5)
        r[f"ej11_df_{nom}"] = cient(df, 2)
        r[f"ej11_hz_{nom}"] = coma(df * 4e6 / 32, 0) + " Hz"
    so = _modelo("soluciones/60-e9-so-cfar", "modelo_54e9")
    esp = CF.espectro_ruido(np.random.default_rng(54), 200)
    f_so = sum(sum(so.cfar_so(S_)) for S_ in esp)
    f_ca = sum(sum(CF.cfar(S_)[0]) for S_ in esp)
    n_ = 200 * (CF.KMAX - CF.KMIN + 1)
    r["ej9_falsas_so"], r["ej9_falsas_ca"], r["ej9_n"] = coma(f_so), coma(f_ca), coma(n_)
    r["ej9_pfa_so"], r["ej9_pfa_ca"] = cient(f_so / n_), cient(f_ca / n_)
    r["ej9_veces"] = coma(f_so / max(f_ca, 1), 1)

    # simulaciones del modelo
    sim = leer("60-sim.json") or {}
    if "ruido" in sim:
        z = sim["ruido"]
        r["pfa_ruido"] = cient(z["pfa_todos"])
        r["pfa_ruido_n"] = coma(z["ensayos_todos"])
        r["pfa_ruido_dentro"] = cient(z["pfa_dentro"])
        r["pfa_ruido_falsas"] = coma(int(round(z["pfa_todos"] * z["ensayos_todos"])))
        r["bandas_ruido"] = coma(z["n"])
    if "pfa" in sim:
        p = sim["pfa"]
        r["pfa_mod"] = cient(p["pfa"][-1])
        r["pfa_mod_n"] = coma(p["ensayos"])
    if "pd" in sim:
        pdd = sim["pd"]
        r["pd_por_punto"] = coma(pdd["por_punto"])
        for c, v in pdd["pd"].items():
            s = next((x for x, y in zip(pdd["snr"], v) if y >= 0.9), None)
            r[f"snr90_{c.lower()}"] = db(s, 0) if s is not None else "—"
    # FPGA simulada: 60a
    pf = leer("trazas/60a-cfar-pfa.json")
    if pf:
        r["pfa_fpga"] = cient(pf["falsas"] / pf["ensayos"])
        r["pfa_fpga_falsas"] = coma(pf["falsas"])
        r["pfa_fpga_n"] = coma(pf["ensayos"])
        r["pfa_fpga_err"] = cient(math.sqrt(pf["falsas"]) / pf["ensayos"])
    # FPGA simulada: 60b
    bb = leer("trazas/60b-banco.json")
    if bb:
        sen = bb["senales"]
        r["bandas"] = coma(bb["bandas"])
        r["senales"] = coma(len(sen))
        det = [s for s in sen if s["detectada"]]
        r["detectadas"] = coma(len(det))
        snrs = sorted({s["snr"] for s in sen})
        for snr in snrs:
            g_ = [s for s in sen if s["snr"] == snr]
            d_ = [s for s in g_ if s["detectada"]]
            k = f"{int(snr)}".replace("-", "m")
            r[f"pd_fpga_{k}"] = pc(len(d_) / len(g_))
            r[f"n_fpga_{k}"] = coma(len(g_))
            if d_:
                r[f"acierto_fpga_{k}"] = pc(np.mean([s["decidida"] == s["clase"] for s in d_]))
        bien = [s for s in det if s["decidida"] == s["clase"]]
        r["acierto_fpga"] = pc(len(bien) / len(det))
        alto = [s for s in det if s["snr"] >= 5]
        r["acierto_fpga_5"] = pc(np.mean([s["decidida"] == s["clase"] for s in alto]))
        r["falsas_canal"] = coma(bb["falsas"])
        r["libres_canal"] = coma(bb["canales_libres"])
        r["pfa_canal_fpga"] = cient(bb["falsas"] / bb["canales_libres"]) if bb["falsas"] else "0"
        c = bb["ciclos"]
        r["ciclos_det"] = coma(int(np.median([x["mascara"] for x in c])))
        r["c_det"] = coma(int(np.median([x["mascara"] for x in c])) - (1 << 3) * 128 - FFT.latencia(128)
                          - CF.ciclos_barrido())
        dt = [b_ - a_ for x in c for a_, b_ in zip([x["mascara"]] + x["cls"][:-1], x["cls"])]
        r["ciclos_canal_min"] = coma(int(min(dt)))
        r["ciclos_canal_max"] = coma(int(max(dt)))
        r["ciclos_canal"] = coma(int(np.median(dt)))
        r["ciclos_extra"] = coma(int(np.median(dt)) - D * (DESC + LB))
        nmax = max(len(x["cls"]) for x in c)
        r["ciclos_fin_max"] = coma(int(max(x["fin"] for x in c)))
        r["canales_max"] = coma(nmax)
        # tiempos en la Kria y con la Pluto
        tc = float(np.median(dt))
        td = float(np.median([x["mascara"] for x in c]))
        fk = f_kria() * 1e6
        r["f_kria"] = coma(int(f_kria())) + " MHz"
        r["fs_kria"] = coma(int(f_kria())) + " MS/s"
        for nom, f in (("kria", fk), ("pluto", 4e6)):
            r[f"t_det_{nom}"] = coma(td / f * 1e6, 1 if f > 1e7 else 0) + " µs"
            r[f"t_canal_{nom}"] = coma(tc / f * 1e6, 1 if f > 1e7 else 0) + " µs"
            r[f"t_4_{nom}"] = (coma((td + 4 * tc) / f * 1e6, 0) + " µs") if f > 1e7 else \
                (coma((td + 4 * tc) / f * 1e3, 1) + " ms")
            r[f"t_15_{nom}"] = coma((td + 15 * tc) / f * 1e3, 2) + " ms"
        r["veces_tiempo_real"] = coma(fk / 4e6, 0)
        for nom, f in (("250", 250e6), ("6144", 61.44e6)):
            r[f"ej6_t4_{nom}"] = coma((td + 4 * tc) / f * 1e6, 1) + " µs"
        r["ej6_gana"] = pc(td / (td + 4 * tc), 1)
        r["ej6_t4_dos"] = coma((td + 2 * tc) / 250e6 * 1e6, 1) + " µs"
    # red (entrenamiento con el modelo)
    res = json.loads((REPO / "hdl" / "60b-radio-cognitiva" / "resultados.json").read_text(encoding="utf-8"))
    r["red_entrena"] = coma(res["n_entrena"])
    r["red_s1"] = coma(res["S1"])
    r["red_acierto"] = pc(res["acierto_entera"], 1)
    r["red_acierto_float"] = pc(res["acierto_float"], 1)
    r["red_prueba"] = coma(res["n_prueba_por_snr"] * len(res["por_snr"]))
    for s, v in res["por_snr"].items():
        r[f"red_acierto_{s.replace('-', 'm')}"] = pc(v["entera"])
    r["red_param"] = coma(8 * 16 + 16 + 16 * 5 + 5)
    # recursos
    for nom, d_ in (("a", "60a-cfar"), ("b", "60b-radio-cognitiva")):
        ev = leer(f"{d_}.json")
        if not ev:
            continue
        for fam, s in ev.get("sintesis", {}).items():
            if "recursos" not in s:
                continue
            for rec in ("lut", "ff", "bram", "dsp"):
                v = s["recursos"][rec]
                r[f"{rec}_{nom}_{fam}"] = coma(v, 1) if isinstance(v, float) and v != int(v) else coma(int(v))
            if s.get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 1) + " MHz"
            if fam == "kria":
                r[f"objetivo_{nom}_kria"] = coma(s["objetivo_mhz"]) + " MHz"
                r[f"wns_{nom}_kria"] = coma(s["wns_ns"], 3) + " ns" if s["wns_ns"] is not None else "—"
                r[f"cumple_{nom}_kria"] = "cumple" if s["cumple"] else "no cumple"
    e85 = leer("60b-ecp5-85k.json")
    if e85:
        tot = e85["total"]
        for rec in ("lut", "ff", "bram", "dsp"):
            r[f"{rec}_b_ecp5"] = coma(int(tot[rec]))
        if e85.get("fmax_mhz"):
            r["fmax_b_ecp5_85k"] = coma(e85["fmax_mhz"], 1) + " MHz"
        u = e85.get("utilizacion", {})
        for celda, nom in (("MULT18X18D", "dsp"), ("TRELLIS_SLICE", "slice"), ("DP16KD", "bram"),
                           ("TRELLIS_COMB", "comb"), ("TRELLIS_FF", "ffu")):
            if celda in u:
                r[f"ecp5_85k_{nom}"] = f"{coma(u[celda][0])} de {coma(u[celda][1])}"
                r[f"ecp5_85k_{nom}_pc"] = pc(u[celda][0] / u[celda][1])
        for b_, v in e85["bloques"].items():
            r[f"dsp_ecp5_{b_}"] = coma(int(v["dsp"]))
        cad = e85["bloques"]["ddc"]["dsp"] + e85["bloques"]["rasgos"]["dsp"]
        r["ej8_dsp_cadena"] = coma(int(cad))
        r["ej8_ahorro"] = coma(int(e85["bloques"]["ddc"]["dsp"]) - 4)
        if k26:
            r["ej8_cadenas"] = coma(int(k26["dsp_disponibles"] // cad))
            r[f"lut_ecp5_{b_}"] = coma(int(v["lut"]))
            r[f"bram_ecp5_{b_}"] = coma(int(v["bram"]))
        u25 = e85.get("ecp5_25k", {}).get("utilizacion", {})
        if "MULT18X18D" in u25:                      # lo que nextpnr cuenta antes de rendirse en la 25K
            r["dsp_ecp5_25k"] = coma(u25["MULT18X18D"][1])
            r["dsp_pide_25k"] = coma(u25["MULT18X18D"][0])
        if "MULT18X18D" in u:
            r["dsp_ecp5_85k"] = coma(u["MULT18X18D"][1])
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False, indent=0)
