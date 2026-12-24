"""Cifras del capítulo 15 (Lattice y la cadena abierta): {=cap15.clave}.

Salen de la evidencia del banco (evidencia/15a-histograma.json), de las medidas con las herramientas abiertas
(evidencia/15-medidas.json, que escribe hdl/15a-histograma/placas/medir.py: bitstreams, mosaicos, pasadas de
yosys, fuzzer, SPRAM y caminos críticos), del modelo de hdl/15a-histograma y de NumPy.
Las funciones y tablas de este módulo las usan también figuras/15_graficas.py y figuras/15_figuras.py.

Uso: python calculos/cap15.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import random
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


HIST = _modelo("15a-histograma")
MED = json.loads((EVID / "15-medidas.json").read_text(encoding="utf-8"))
EV = json.loads((EVID / "15a-histograma.json").read_text(encoding="utf-8"))["sintesis"]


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


# ---------------------------------------------------------------- CRAM de la iCE40
MOS = MED["mosaicos_15a"]
NOMBRE_TIPO = {"logic": "lógica", "io": "E/S", "ramb": "BRAM (abajo)", "ramt": "BRAM (arriba)",
               "dsp0": "DSP", "dsp1": "DSP", "dsp2": "DSP", "dsp3": "DSP", "ipcon": "IP fija"}


def tipos():
    """[(nombre, bits, número de mosaicos, anchura)] agrupados por tipo y anchura."""
    g = {}
    for t in MOS:
        clave = (NOMBRE_TIPO.get(t["tipo"], t["tipo"]).split(" (")[0], t["ancho"])
        g[clave] = g.get(clave, 0) + 1
    out = [(n, c * 16 * w, c, w) for (n, w), c in g.items()]
    return sorted(out, key=lambda x: -x[1])


TIPOS = tipos()
BITS_MOSAICOS = sum(t[1] for t in TIPOS)


def entropia(p):
    p = np.clip(np.asarray(p, float), 1e-300, 1 - 1e-16)
    return -(p * np.log2(p) + (1 - p) * np.log2(1 - p))


# ---------------------------------------------------------------- yosys
CORTO = {"$_MUX_": "MUX", "$mux": "mux", "$dff": "dff", "$_DFF_P_": "DFF", "SB_DFF": "DFF", "$lut": "LUT",
         "SB_LUT4": "LUT4", "$_OR_": "OR", "$_AND_": "AND", "SB_CARRY": "CARRY", "$sdff": "sdff"}


def resumen_celdas(por_tipo):
    """Los dos tipos de celda más numerosos de una etapa, con nombres cortos."""
    top = sorted(por_tipo.items(), key=lambda x: -x[1])[:2]
    return "\n".join(f"{v} {CORTO.get(k, k.strip('$_'))}" for k, v in top)


PASADAS = [dict(e, celdas=sum(e["por_tipo"].values()), resumen=resumen_celdas(e["por_tipo"])) for e in MED["pasadas"]]
FUZZ = MED["fuzz"]


def fuzz_partido():
    """Falsos medios por bit de tabla tras k diseños, separando los bits del mosaico que cambian entre diseños
    de los que valen siempre lo mismo. Devuelve (k, falsos entre los que cambian, falsos entre los constantes,
    número de bits que cambian, número de constantes)."""
    mos, inits, K = FUZZ["mosaicos"], FUZZ["inits"], FUZZ["K"]
    N = len(mos[0])
    bits = [[int(mos[k][i]) for k in range(K)] for i in range(N)]
    varia = [i for i in range(N) if 0 < sum(bits[i]) < K]
    const = [i for i in range(N) if i not in set(varia)]
    out = []
    for kk in range(1, K + 1):
        fv = fc = 0
        for j in range(8):
            for b in range(16):
                pat = [(inits[k][j] >> b) & 1 for k in range(kk)]
                fv += sum(1 for i in varia if bits[i][:kk] == pat) - 1
                fc += sum(1 for i in const if bits[i][:kk] == pat)
        out.append((kk, fv / 128, fc / 128))
    return out, len(varia), len(const)


FUZZ_P, FUZZ_NV, FUZZ_NC = fuzz_partido()


# ---------------------------------------------------------------- histograma: choques y pérdidas
def gauss_discreta(sigma, B=10, centro=None):
    centro = (1 << (B - 1)) + 0.3 if centro is None else centro
    k = np.arange(1 << B)
    # probabilidad de cada casilla: la gaussiana integrada en [k − ½, k + ½]
    from math import erf
    cdf = np.array([0.5 * (1 + erf((x - centro) / (sigma * math.sqrt(2)))) for x in np.arange(-0.5, (1 << B) + 0.5)])
    p = np.diff(cdf)
    return p / p.sum()


def colision(p):
    return float(np.sum(np.asarray(p) ** 2))


def perdida_teorica(p):
    p = np.asarray(p)
    return float(np.sum(p ** 2 / (1 + p)))


def muestras_gauss(sigma, n, semilla=15, B=10):
    rng = random.Random(semilla)
    c = (1 << (B - 1)) + 0.3
    return [min((1 << B) - 1, max(0, int(round(rng.gauss(c, sigma))))) for _ in range(n)]


def perdida_medida(sigma, n=20000):
    m = muestras_gauss(sigma, n)
    sin = HIST.cuentas(m, anticipa=False)
    return 1 - sum(sin) / n


SIGMAS = [0.25, 0.5, 1, 2, 4, 8, 16, 32]


def _perdida():
    med = [perdida_medida(s) for s in SIGMAS]
    teo = [perdida_teorica(gauss_discreta(s)) for s in SIGMAS]
    m = muestras_gauss(2, 4000, semilla=7)
    con = HIST.cuentas(m)
    sin = HIST.cuentas(m, anticipa=False)
    c = 1 << 9
    return {"sigma": SIGMAS, "medida": med, "teoria": teo, "ejemplo_con": con[c - 8:c + 9],
            "ejemplo_sin": sin[c - 8:c + 9], "n_ejemplo": len(m), "suma_con": sum(con), "suma_sin": sum(sin)}


PERDIDA = _perdida()


def t_saturacion(W, fs, pmax):
    return ((1 << W) - 1) / (fs * pmax)


def tiempo(t):
    if t < 1e-3:
        return coma(t * 1e6, 1) + " µs"
    if t < 1:
        return coma(t * 1e3, 1) + " ms"
    if t < 120:
        return coma(t, 1) + " s"
    if t < 7200:
        return coma(t / 60, 1) + " min"
    return coma(t / 3600, 1) + " h"


# ---------------------------------------------------------------- fuga por debajo del umbral
K_B, Q_E = 1.380649e-23, 1.602176634e-19


def pendiente_s(n, T=300.0):
    """mV por década de corriente: n (kT/q) ln 10."""
    return 1e3 * n * K_B * T / Q_E * math.log(10)


# ---------------------------------------------------------------- cifras
def calcula():
    r = {}
    ice = MED["bitstreams"]["15a-histograma"]["ice40"]
    r["bin_bits"] = coma(ice["bits"])
    r["bin_bytes"] = coma(ice["bytes"])
    r["cram_bits"] = coma(ice["bits_cram"])
    r["bram_bits"] = coma(ice["bits_bram"])
    r["ordenes"] = coma(ice["ordenes"])
    r["bancos_cram"] = coma(len(ice["cram"]))
    anchos = sorted({b["ancho"] for b in ice["cram"]})
    altos = sorted({b["alto"] for b in ice["cram"]})
    r["banco_ancho"] = " y ".join(coma(a) for a in anchos)
    r["banco_alto"] = " y ".join(coma(a) for a in altos)
    r["bram_bancos"] = coma(len(ice["bram"]))
    r["bram_banco_ancho"] = coma(ice["bram"][0]["ancho"])
    r["bram_banco_alto"] = coma(ice["bram"][0]["alto"])
    r["mosaicos_bits"] = coma(BITS_MOSAICOS)
    r["mosaicos_n"] = coma(len(MOS))
    r["relleno_bits"] = coma(ice["bits_cram"] - BITS_MOSAICOS)
    r["relleno_pct"] = pct((ice["bits_cram"] - BITS_MOSAICOS) / ice["bits_cram"])
    r["cabecera_bits"] = coma(ice["bits"] - ice["bits_cram"] - ice["bits_bram"])
    r["bram_bloques_bits"] = coma(30 * 4096)
    por = {t[0] + str(t[3]): t for t in TIPOS}
    for n, t in [("logica", "lógica54"), ("es", "E/S18"), ("bram", "BRAM42")]:
        if t in por:
            r[f"n_{n}"] = coma(por[t][2])
            r[f"bits_{n}"] = coma(por[t][1])
    r["frac_logica"] = pct(por["lógica54"][1] / BITS_MOSAICOS, 0)
    usados = [t for t in MOS if t["unos"] > 0]
    r["mosaicos_usados"] = coma(len(usados))
    r["mosaicos_logica_usados"] = coma(sum(1 for t in usados if t["tipo"] == "logic"))
    r["unos_cram"] = coma(ice["unos_cram"])
    r["p_cram_ice40"] = pct(ice["unos_cram"] / ice["bits_cram"], 2)
    # entropía y compresión (ECP5)
    for nom, clave in (("15a-histograma", "15a"), ("06a-barrido", "06a"), ("43a-nco", "43a")):
        e = MED["bitstreams"][nom].get("ecp5")
        if not e:
            continue
        p = e["unos"] / e["bits"]
        h = float(entropia(p))
        r[f"p_{clave}"] = pct(p, 2)
        r[f"h_{clave}"] = coma(h, 3) + " bits"
        r[f"cota_{clave}"] = coma(round(e["bits"] * h / 8 / 1024, 1), 1) + " KiB"
        r[f"bit_{clave}"] = coma(round(e["bits"] / 8 / 1024, 1), 1) + " KiB"
        r[f"comp_{clave}"] = coma(round(e["bits_comprimido"] / 8 / 1024, 1), 1) + " KiB"
        r[f"razon_{clave}"] = coma(e["bits"] / e["bits_comprimido"], 1)
        r[f"razon_cota_{clave}"] = coma(1 / h, 1)
        r[f"comp_sobre_cota_{clave}"] = pct(e["bits_comprimido"] / (e["bits"] * h) - 1, 0)
        r[f"arcos_{clave}"] = coma(e["arcos"])
        r[f"mosaicos_ecp5_{clave}"] = coma(e["mosaicos_configurados"])
    r["comp_sobre_cota"] = r["comp_sobre_cota_15a"] + " por encima"
    r["h_1pct"] = coma(float(entropia(0.01)), 3) + " bits"
    # fuzz
    N = FUZZ["N"]
    r["fuzz_n"] = coma(N)
    r["fuzz_k"] = coma(FUZZ["K"])
    r["fuzz_kmin"] = coma(math.log2(N - 1), 1)
    r["fuzz_hallados"] = coma(len(FUZZ["hallados"]))
    r["fuzz_varian"] = coma(FUZZ["bits_que_varian"])
    cand = np.array(FUZZ["candidatos"], float) - 1
    for k in (4, 8, 10, 12):
        r[f"fuzz_falsos_{k}"] = coma(float(cand[k - 1].mean()), 2)
        r[f"fuzz_teo_{k}"] = coma((N - 1) * 2.0 ** -k, 2)
    r["fuzz_nv"] = coma(FUZZ_NV)
    r["fuzz_nc"] = coma(FUZZ_NC)
    for k in (4, 8):
        r[f"fuzz_var_{k}"] = coma(FUZZ_P[k - 1][1], 2)
        r[f"fuzz_var_teo_{k}"] = coma((FUZZ_NV - 1) * 2.0 ** -k, 2)
        r[f"fuzz_const_{k}"] = coma(FUZZ_P[k - 1][2], 2)
        r[f"fuzz_const_teo_{k}"] = coma(FUZZ_NC * 2.0 ** -k, 2)
    unicos = [k + 1 for k in range(FUZZ["K"]) if np.all(cand[k] == 0)]
    r["fuzz_k_unico"] = coma(unicos[0]) if unicos else "más de " + coma(FUZZ["K"])
    r["fuzz_chip_bits"] = coma(ice["bits_cram"])
    r["fuzz_kmin_chip"] = coma(math.log2(ice["bits_cram"]), 1)
    ej = sorted(FUZZ["hallados"].items(), key=lambda x: (x[0].split(".")[0], int(x[0].split("[")[1][:-1])))
    lc0 = {k: v for k, v in ej if k.startswith("lc0.")}
    if "lc0.INIT[0]" in lc0:
        r["fuzz_lc0_0"] = f"fila {lc0['lc0.INIT[0]'][0]}, columna {lc0['lc0.INIT[0]'][1]}"
    filas = sorted({v[0] for v in FUZZ["hallados"].values()})
    cols = sorted({v[1] for v in FUZZ["hallados"].values()})
    r["fuzz_cols"] = f"{cols[0]} a {cols[-1]}"
    r["fuzz_filas"] = f"{filas[0]} a {filas[-1]}"
    # pasadas de yosys
    p = {e["etapa"]: e for e in PASADAS}
    r["pasada_begin"] = coma(p["begin"]["celdas"])
    r["pasada_coarse"] = coma(p["coarse"]["celdas"])
    r["pasada_final"] = coma(p["check"]["celdas"])
    r["pasada_maxima"] = coma(max(e["celdas"] for e in PASADAS))
    r["pasada_max_etapa"] = max(PASADAS, key=lambda e: e["celdas"])["etapa"]
    # SPRAM
    sp = MED["spram"]
    r["spram_normal_bram"] = coma(sp["normal"].get("SB_RAM40_4K", 0))
    r["spram_con_bram"] = coma(sp["spram"].get("SB_RAM40_4K", 0))
    r["spram_con_spram"] = coma(sp["spram"].get("SB_SPRAM256KA", 0))
    # no_rw_check
    rw = MED["rw_check"]

    def ff(d):
        return sum(v for k, v in d.items() if "DFF" in k or k == "TRELLIS_FF")

    def lut(d):
        return sum(v for k, v in d.items() if k.startswith(("LUT", "SB_LUT")))
    for fam in ("ice40", "ecp5", "gowin"):
        r[f"rw_ff_sin_{fam}"] = coma(ff(rw[f"{fam}_sin"]))
        r[f"rw_ff_con_{fam}"] = coma(ff(rw[f"{fam}_con"]))
        r[f"rw_lut_sin_{fam}"] = coma(lut(rw[f"{fam}_sin"]))
        r[f"rw_lut_con_{fam}"] = coma(lut(rw[f"{fam}_con"]))
    # síntesis del banco
    for fam in ("ice40", "ecp5", "gowin", "xilinx", "nexus", "efinix", "intel", "gatemate"):
        s = EV[fam]["recursos"]
        for k in ("lut", "ff", "bram", "acarreo"):
            r[f"{k}_{fam}"] = coma(s[k])
        if EV[fam].get("fmax_mhz"):
            r[f"fmax_{fam}"] = coma(EV[fam]["fmax_mhz"], 1) + " MHz"
    k26 = EV["kria"]
    r["kria_objetivo"] = coma(k26["objetivo_mhz"]) + " MHz"
    r["kria_wns"] = coma(k26["wns_ns"], 3) + " ns"
    r["kria_lut"] = coma(k26["recursos"]["lut"])
    r["kria_ff"] = coma(k26["recursos"]["ff"])
    r["kria_bram"] = coma(k26["recursos"]["bram"], 1)
    r["kria_fmax"] = coma(k26["fmax_mhz"], 0) + " MHz"
    # caminos
    for fam, pasos in MED["caminos"].items():
        tot = sum(x for _, x in pasos)
        r[f"camino_{fam}"] = coma(tot, 2) + " ns"
        r[f"camino_rutado_{fam}"] = coma(sum(x for t, x in pasos if t == "routing"), 2) + " ns"
        r[f"camino_logica_{fam}"] = coma(sum(x for t, x in pasos if t == "logic"), 2) + " ns"
        r[f"camino_cq_{fam}"] = coma(pasos[0][1], 2) + " ns"
        r[f"camino_pasos_{fam}"] = coma(sum(1 for t, _ in pasos if t == "logic"))
    import re
    m = re.search(r"ICESTORM_LC:\s+(\d+)/\s*(\d+)", (EVID / "caminos" / "15a-ice40.txt").read_text())
    r["lc_ice40_pct"] = pct(int(m.group(1)) / int(m.group(2)), 0)
    r["lc_ice40"] = coma(int(m.group(1)))
    # histograma
    p1 = gauss_discreta(1)
    r["col_s1"] = coma(colision(p1), 3)
    r["col_s1_aprox"] = coma(1 / (2 * math.sqrt(math.pi)), 3)
    r["col_s8"] = coma(colision(gauss_discreta(8)), 4)
    r["col_s8_aprox"] = coma(1 / (16 * math.sqrt(math.pi)), 4)
    r["col_unif"] = coma(1 / 1024, 5)
    for s, k in ((1, "s1"), (8, "s8"), (0.5, "s05")):
        i = SIGMAS.index(s)
        r[f"perd_med_{k}"] = pct(PERDIDA["medida"][i], 2)
        r[f"perd_teo_{k}"] = pct(PERDIDA["teoria"][i], 2)
    r["perd_ej_con"] = coma(PERDIDA["suma_con"])
    r["perd_ej_sin"] = coma(PERDIDA["suma_sin"])
    r["perd_ej_n"] = coma(PERDIDA["n_ejemplo"])
    fs = 25e6
    r["tsat_s1"] = tiempo(t_saturacion(18, fs, gauss_discreta(1).max()))
    r["tsat_unif"] = tiempo(t_saturacion(18, fs, 1 / 1024))
    r["tsat_s1_w16"] = tiempo(t_saturacion(16, fs, gauss_discreta(1).max()))
    r["tsat_s1_w32"] = tiempo(t_saturacion(32, fs, gauss_discreta(1).max()))
    r["pmax_s1"] = coma(float(gauss_discreta(1).max()), 3)
    r["cuenta_max"] = coma((1 << 18) - 1)
    # fuga
    r["s_n1"] = coma(pendiente_s(1), 1) + " mV"
    r["s_n13"] = coma(pendiente_s(1.3), 1) + " mV"
    r["fuga_100mv"] = coma(10 ** (100 / pendiente_s(1.3)), 0)
    r["s_n1_350"] = coma(pendiente_s(1, 350), 1) + " mV"
    r.update(ejercicios())
    return r


def bloques(D, W, formas):
    """Bloques de memoria para D × W con las formas (profundidad, anchura) de un bloque: el mínimo."""
    return min(math.ceil(D / d) * math.ceil(W / w) for d, w in formas)


FORMAS_18K = [(16384, 1), (8192, 2), (4096, 4), (2048, 9), (1024, 18), (512, 36)]
FORMAS_4K = [(256, 16), (512, 8), (1024, 4), (2048, 2)]


def ejercicios():
    r = {}
    # 2
    r["ej2_sigma"] = coma(1024 / (2 * math.sqrt(math.pi)), 0)
    # 3
    k99 = math.log2((864 - 1) / -math.log(0.99))
    r["ej3_k99_real"] = coma(k99, 1)
    r["ej3_k99"] = coma(math.ceil(k99))
    # 4
    h = float(entropia(0.005))
    B = 4e6
    r["ej4_h"] = coma(h, 4) + " bits"
    r["ej4_cota"] = coma(B * h / 1e3, 0) + " kbit"
    r["ej4_t"] = coma(B / (4 * 50e6) * 1e3, 1) + " ms"
    r["ej4_tc"] = coma(B * h / (4 * 50e6) * 1e3, 2) + " ms"
    r["ej4_razon"] = coma(1 / h, 0)
    # 5
    r["ej5_lc"] = coma(54 * 16 // 8)
    # 6
    s25, s85 = pendiente_s(1.3, 298.15), pendiente_s(1.3, 358.15)
    r["ej6_s25"] = coma(s25, 1) + " mV"
    r["ej6_s85"] = coma(s85, 1) + " mV"
    fac = 10 ** (350 * (1 / s25 - 1 / s85))
    r["ej6_factor"] = coma(fac, 1)
    r["ej6_i85"] = coma(fac, 1) + " nA"
    r["ej6_dv"] = coma(350 * (s85 / s25 - 1), 0) + " mV"
    # 7
    n = 2e5 * 0.03 * 3600
    w = math.ceil(math.log2(n + 1))
    r["ej7_n"] = coma(int(n))
    r["ej7_w"] = coma(w)
    r["ej7_ecp5"] = coma(bloques(4096, w, FORMAS_18K))
    r["ej7_ice40"] = coma(bloques(4096, w, FORMAS_4K))
    r["ej7_bits"] = coma(4096 * w)
    # 8
    p3 = gauss_discreta(3, B=12)
    col = colision(p3)
    per = perdida_teorica(p3)
    r["ej8_col"] = coma(col, 4)
    r["ej8_col_aprox"] = coma(1 / (2 * math.sqrt(math.pi) * 3), 4)
    r["ej8_perdida"] = pct(per, 2)
    r["ej8_perdidas_s"] = coma(65e6 * per / 1e6, 1) + " millones"
    r["ej8_pmax"] = coma(float(p3.max()), 3)
    r["ej8_t18"] = tiempo(t_saturacion(18, 65e6, p3.max()))
    r["ej8_t24"] = tiempo(t_saturacion(24, 65e6, p3.max()))
    r["ej8_ebr"] = coma(bloques(4096, 24, FORMAS_4K))
    # 9
    seg = json.loads((EVID / "15-e9-histograma-segmentado.json").read_text())["sintesis"]
    r["ej9_fmax_ecp5"] = coma(seg["ecp5"]["fmax_mhz"], 1) + " MHz"
    r["ej9_ff_ecp5"] = coma(seg["ecp5"]["recursos"]["ff"])
    r["ej9_lut_ecp5"] = coma(seg["ecp5"]["recursos"]["lut"])
    # 11
    r["ej11_ebr"] = coma(bloques(16384, 16, FORMAS_4K))
    return r


if __name__ == "__main__":
    print(json.dumps(calcula(), ensure_ascii=False, indent=1))
