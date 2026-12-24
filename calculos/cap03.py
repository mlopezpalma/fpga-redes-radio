"""Cifras del capítulo 3 (Lógica síncrona y temporización): {=cap03.clave}.

Todo sale de aquí: de la evidencia del banco (evidencia/03*.json), de los informes de camino crítico de nextpnr y de
Vivado guardados en evidencia/caminos/03*, del modelo de hdl/03b-sincronizador o de NumPy.
Las funciones de este módulo las usan también figuras/03_graficas.py y figuras/03_figuras.py.

Uso: python calculos/cap03.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import re
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True   # importar los modelos no debe dejar __pycache__ en hdl/

REPO = Path(__file__).resolve().parents[1]
CAMINOS = REPO / "evidencia" / "caminos"
ANIO = 365.25 * 86400            # s
EDAD_UNIVERSO = 1.38e10          # años (Planck 2018: 13,8·10⁹ años)


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


SINC = _modelo("03b-sincronizador")
HORNER = _modelo("03a-segmentado")
DISENOS = {1: "03d-segmentado-1", 2: "03c-segmentado-2", 4: "03a-segmentado"}   # segmentos → diseño


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def potencia(v, dec=1):
    """1,5·10⁴⁶ con superíndices Unicode."""
    e = int(math.floor(math.log10(abs(v))))
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    return f"{coma(v / 10 ** e, dec)}·10{str(e).translate(sup)}"


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def fmax(segmentos, familia):
    s = evidencia(DISENOS[segmentos])["sintesis"][familia]
    return s["fmax_mhz"]


def camino(segmentos, familia="ecp5"):
    """Del informe de nextpnr: clk-to-q del origen, retardos de lógica y de rutado, y nombres de origen y destino."""
    t = (CAMINOS / f"{DISENOS[segmentos]}-{familia}.txt").read_text(encoding="utf-8")
    cq = re.search(r"clk-to-q\s+([\d.]+)\s+[\d.]+\s+Source\s+(\S+)", t)
    su = re.findall(r"setup\s+([\d.]+)\s+[\d.]+\s+Source\s+(\S+)", t)
    tot = re.search(r"([\d.]+) ns logic, ([\d.]+) ns routing", t)
    logica, rutado = float(tot.group(1)), float(tot.group(2))
    t_cq, t_su = float(cq.group(1)), float(su[-1][0]) if su else 0.0
    return {"cq": t_cq, "su": t_su, "logica": logica, "rutado": rutado, "comb": logica - t_cq - t_su,
            "total": logica + rutado, "origen": cq.group(2)}


def vivado_tiempos(nombre):
    """WNS y WHS del informe de Vivado copiado a evidencia/caminos/<nombre>-kria-tiempos.txt."""
    t = (CAMINOS / f"{nombre}-kria-tiempos.txt").read_text(encoding="utf-8")
    m = re.search(r"WNS\(ns\)\s+TNS\(ns\).*?WHS\(ns\).*?\n\s*-+.*?\n\s*(-?[\d.]+)\s+(-?[\d.]+)\s+\d+\s+\d+\s+"
                  r"(-?[\d.]+)\s+(-?[\d.]+)", t, re.S)
    return {"wns": float(m.group(1)), "whs": float(m.group(3))}


def vivado_camino(nombre, tipo="Setup"):
    """Desglose del peor camino de setup o de hold del informe de Vivado (ns): retardo de reloj en origen y
    destino, t_cq, lógica y rutado de datos, incertidumbre, t_su o t_h, llegada, requerido y holgura."""
    t = (CAMINOS / f"{nombre}-kria-tiempos.txt").read_text(encoding="utf-8")
    ini = t.index("Max Delay Paths" if tipo == "Setup" else "Min Delay Paths")
    b = t[ini:]
    b = b[:b.index("slack ") + 60]
    num = r"(-?[\d.]+)"
    r = {"scd": float(re.search(r"Source Clock Delay\s+\(SCD\):\s+" + num, b).group(1)),
         "dcd": float(re.search(r"Destination Clock Delay\s+\(DCD\):\s+" + num, b).group(1)),
         "cq": float(re.search(r"\(Prop_\w+\)\s*\n\s+" + num, b).group(1)),   # primer elemento: t_cq
         "datos": float(re.search(r"Data Path Delay:\s+" + num, b).group(1)),
         "logica": float(re.search(r"\(logic " + num, b).group(1)),
         "rutado": float(re.search(r"route " + num, b).group(1)),
         "niveles": int(re.search(r"Logic Levels:\s+(\d+)", b).group(1)),
         "llegada": abs(float(re.search(r"arrival time\s+" + num, b).group(1))),
         "requerido": float(re.search(r"required time\s+" + num, b).group(1)),
         "holgura": float(re.search(r"slack\s+" + num, b).group(1))}
    inc = re.search(r"clock uncertainty\s+" + num, b)
    r["incert"] = -float(inc.group(1)) if inc else 0.0
    # Vivado suma el «Setup» del biestable al tiempo requerido con su signo: t_su = −ese valor
    m = re.search(r"\((Setup|Hold)_\w+\)\s*\n\s+" + num, b)
    r["su" if tipo == "Setup" else "h"] = -float(m.group(2)) if tipo == "Setup" else float(m.group(2))
    r["periodo"] = float(re.search(r"Requirement:\s+" + num, b).group(1))
    return r


# ---------------------------------------------------------------- segmentación: T(S) = t_ov + T_c/S
def ajuste_segmentos(familia):
    """Mínimos cuadrados de 1/f_max = t_ov + T_c/S con los tres diseños medidos. Devuelve (t_ov, T_c) en ns."""
    S = np.array(sorted(DISENOS))
    T = np.array([1000 / fmax(s, familia) for s in S])
    A = np.vstack([np.ones_like(S, dtype=float), 1 / S]).T
    t_ov, t_c = np.linalg.lstsq(A, T, rcond=None)[0]
    return float(t_ov), float(t_c)


def periodo(S, t_ov, t_c):
    return t_ov + t_c / S


def area(segmentos, familia="ecp5"):
    r = evidencia(DISENOS[segmentos])["sintesis"][familia]["recursos"]
    return r["lut"] + r["ff"]


def s_optimo(familia="ecp5"):
    """S que minimiza área × periodo con A(S) = A0 + S·A_r y T(S) = t_ov + T_c/S."""
    t_ov, t_c = ajuste_segmentos(familia)
    a1, a4 = area(1, familia), area(4, familia)
    a_r = (a4 - a1) / 3
    a0 = a1 - a_r
    return math.sqrt(a0 * t_c / (a_r * t_ov)), a0, a_r


# ---------------------------------------------------------------- metaestabilidad
# Ginosar (2011), ASIC de 28 nm: τ = 10 ps, T_W = 20 ps, F_C = 1 GHz, F_D = 100 MHz, S = T_C.
GINOSAR = {"tau": 10e-12, "tw": 20e-12, "fc": 1e9, "fd": 100e6}


def mtbf(tr, tau, tw, fc, fd):
    """MTBF en segundos: e^(t_r/τ) / (T_W·f_c·f_d)."""
    return math.exp(tr / tau) / (tw * fc * fd)


def mtbf_vivado():
    """Las cadenas del informe report_synchronizer_mtbf: (MTBF en años, toggles/s, f muestreo, t_r en ns, red)."""
    t = (CAMINOS / "03b-kria-mtbf.txt").read_text(encoding="utf-8")
    filas = re.findall(r"^\|\s*\d+\s*\|\s*([\d.e+]+) years\s*\|\s*([\d.]+)\s*\|\s*([\d.]+)\s*\|\s*([\d.]+)\s*\|"
                       r"\s*(\S+)\s*\|\s*(\S+)\s*\|\s*(\d+)\s*\|\s*(\S+)", t, re.M)
    return [{"anios": float(a), "fd": float(d) * 1e6, "fc": float(c) * 1e6, "tr": float(s) * 1e-9,
             "origen": o, "destino": de, "etapas": int(n), "red": r} for a, d, c, s, o, de, n, r in filas]


def ajuste_k26():
    """τ y T_W del K26 que reproducen las cadenas de Vivado: ln(MTBF·f_c·f_d) = t_r/τ − ln T_W."""
    f = mtbf_vivado()
    A = np.array([[x["tr"], -1.0] for x in f])
    b = np.array([math.log(x["anios"] * ANIO * x["fc"] * x["fd"]) for x in f])
    (inv_tau, ln_tw), res, *_ = np.linalg.lstsq(A, b, rcond=None)
    pred = A @ np.array([inv_tau, ln_tw])
    return 1 / inv_tau, math.exp(ln_tw), float(np.max(np.abs(pred - b)) / math.log(10))


def sobrecarga_k26():
    """Lo que cada etapa del sincronizador resta al periodo: t_cq + t_su + t_ruta = T − t_r/N."""
    return [1 / x["fc"] - x["tr"] / x["etapas"] for x in mtbf_vivado()]


# ---------------------------------------------------------------- cruce de dominios (modelo de 03b)
def latencias_pulso(tb=SINC.TB, n_fases=300):
    """Retraso de pulso_b respecto del flanco de A que registra el pulso, en periodos de B, con n desfases."""
    r = []
    for d in np.linspace(37, tb - 37, n_fases).astype(int):
        d = int(d) | 1                       # impar: nunca coincide con un flanco de A
        ent = [(1, 0, 0, 0, 0)] * 3 + [(0, 0, 0, 0, 0)] * 5 + [(0, 0, 1, 0, 0)] + [(0, 0, 0, 0, 0)] * 12
        _, b = SINC.simula(ent, [1] * 3, tb=tb, desfase=d)
        tp = next(x[4] for x in b if x[1])
        r.append((tp - 8 * SINC.TA) / tb)
    return np.array(r)


def perdida_pares(separacion_a, tb, n_fases=200):
    """Fracción de pares de pulsos separados `separacion_a` ciclos de A que se pierden (el par entero)."""
    perdidos = 0
    for d in np.linspace(37, tb - 37, n_fases).astype(int):
        d = int(d) | 1
        ent = [(1, 0, 0, 0, 0)] * 3 + [(0, 0, 0, 0, 0)] * 4 + [(0, 0, 1, 0, 0)]
        ent += [(0, 0, 0, 0, 0)] * (separacion_a - 1) + [(0, 0, 1, 0, 0)] + [(0, 0, 0, 0, 0)] * 12
        _, b = SINC.simula(ent, [1] * 3, tb=tb, desfase=d)
        perdidos += sum(x[1] for x in b) == 0
    return perdidos / n_fases


def periodos_envio(tb, n=400, desfase=SINC.DESFASE_B):
    """Tiempo entre envíos aceptados con envia_a siempre alto (ps)."""
    ent = [(1, 0, 0, 0, 0)] * 3 + [(0, 0, 0, 1, k % 256) for k in range(n)]
    a, _ = SINC.simula(ent, [1] * 3, tb=tb, desfase=desfase)
    # se acepta un envío en el flanco en que ocupado pasa de 0 a 1
    k_acept = [k for k in range(4, len(a)) if a[k] and not a[k - 1]]
    return np.diff(k_acept) * SINC.TA


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # niveles de LUT
    for n in (16, 32, 64):
        for k in (4, 6):
            r[f"niveles_{n}_k{k}"] = str(math.ceil(math.log(n) / math.log(k) - 1e-12))
    # caminos críticos de nextpnr en la ECP5
    for S in (1, 2, 4):
        c = camino(S, "ecp5")
        r[f"cq_s{S}"] = coma(c["cq"], 2) + " ns"
        r[f"su_s{S}"] = coma(c["su"], 2) + " ns"
        r[f"logica_s{S}"] = coma(c["logica"], 2) + " ns"
        r[f"rutado_s{S}"] = coma(c["rutado"], 2) + " ns"
        r[f"total_s{S}"] = coma(c["total"], 2) + " ns"
        r[f"origen_s{S}"] = c["origen"]
    r["cq_ice40"] = coma(camino(1, "ice40")["cq"], 2) + " ns"
    # frecuencias máximas y recursos
    for S, d in DISENOS.items():
        ev = evidencia(d)["sintesis"]
        for fam in ("ice40", "ecp5"):   # la Fmax de Gowin en nextpnr no es fiable: no se imprime
            r[f"fmax_s{S}_{fam}"] = coma(ev[fam]["fmax_mhz"], 0) + " MHz"
        k = ev.get("kria", {})
        if "wns_ns" in k:
            r[f"wns_s{S}_kria"] = coma(k["wns_ns"], 3) + " ns"
            r[f"fmax_s{S}_kria"] = coma(k["fmax_mhz"], 0) + " MHz"
            r[f"objetivo_kria"] = coma(k["objetivo_mhz"]) + " MHz"
            r[f"periodo_kria"] = coma(1000 / k["objetivo_mhz"], 3) + " ns"
        for fam, s in ev.items():
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_s{S}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
    for fam in ("ecp5", "kria"):   # en iCE40 y Gowin nextpnr no cuenta el retardo del DSP: no hay ajuste
        t_ov, t_c = ajuste_segmentos(fam)
        r[f"tov_{fam}"] = coma(t_ov, 2) + " ns"
        r[f"tc_{fam}"] = coma(t_c, 2) + " ns"
        r[f"fasint_{fam}"] = coma(1000 / t_ov, 0) + " MHz"
        r[f"ganancia_{fam}"] = coma(fmax(4, fam) / fmax(1, fam), 1)
        for S in (1, 4):
            r[f"latns_s{S}_{fam}"] = coma((S + 1) * 1000 / fmax(S, fam), 1) + " ns"
    s_opt, a0, a_r = s_optimo("ecp5")
    r["s_opt"] = coma(s_opt, 1)
    r["a0"] = coma(int(round(a0)))
    r["a_r"] = coma(int(round(a_r)))
    # Vivado: holguras del diseño de 4 segmentos
    for S, d in DISENOS.items():
        try:
            v = vivado_tiempos(d)
        except FileNotFoundError:
            continue
        r[f"whs_s{S}"] = coma(v["whs"], 3) + " ns"
    # Vivado: desglose del peor camino de setup y de hold de 03a
    v = vivado_camino("03a-segmentado")
    for k in ("scd", "dcd", "cq", "datos", "logica", "rutado", "incert", "su", "llegada", "requerido", "holgura"):
        r[f"vs_{k}"] = coma(v[k], 3) + " ns"
    r["vs_dcomb"] = coma(v["datos"] - v["cq"], 3) + " ns"
    r["vs_delta"] = coma(v["dcd"] - v["scd"], 3) + " ns"
    r["vs_su_abs"] = coma(abs(v["su"]), 3) + " ns"
    r["vs_niveles"] = str(v["niveles"])
    h = vivado_camino("03a-segmentado", "Hold")
    for k in ("scd", "dcd", "cq", "rutado", "llegada", "h", "holgura"):
        r[f"vh_{k}"] = coma(h[k], 3) + " ns"
    r["vh_requerido"] = coma(abs(h["requerido"]), 3) + " ns"
    r["vh_delta"] = coma(h["dcd"] - h["scd"], 3) + " ns"
    for S in (1, 2):
        r[f"vs_niveles_s{S}"] = str(vivado_camino(DISENOS[S])["niveles"])
    # metaestabilidad: el ejemplo de Ginosar
    g = GINOSAR
    r["g_tasa"] = potencia(g["tw"] * g["fc"] * g["fd"], 0) + " /s"
    r["g_mtbf"] = potencia(mtbf(1 / g["fc"], **g) / ANIO, 0) + " años"
    r["g_mtbf_02"] = coma(mtbf(0.2e-9, **g) / 60, 0) + " minutos"
    # Vivado en el K26
    f = mtbf_vivado()
    for i, x in enumerate(f, 1):
        r[f"v{i}_mtbf"] = potencia(x["anios"]) + " años"
        r[f"v{i}_tr"] = coma(x["tr"] * 1e9, 2) + " ns"
        r[f"v{i}_fd"] = coma(x["fd"] / 1e6, 2) + " M/s"
        r[f"v{i}_fc"] = coma(x["fc"] / 1e6, 0) + " MHz"
        r[f"v{i}_red"] = x["red"]
    r["v_total"] = potencia(1 / sum(1 / x["anios"] for x in f)) + " años"
    tau, tw, err = ajuste_k26()
    r["tau_k26"] = coma(tau * 1e12, 1) + " ps"
    r["tw_k26"] = coma(tw * 1e15, 1) + " fs"
    r["err_ajuste"] = coma(err, 2)
    sob = sobrecarga_k26()
    r["sobrecarga_250"] = coma(sob[0] * 1e9, 2) + " ns"
    r["sobrecarga_300"] = coma(sob[-1] * 1e9, 2) + " ns"
    # un biestable solo (N = 1, t_r de una etapa) frente a dos y tres, a 300 MHz con datos a 10 M/s
    fc, fd = 300e6, 10e6
    for n in (1, 2, 3):
        tr = n * (1 / fc - sob[-1])
        r[f"k26_mtbf_n{n}"] = potencia(mtbf(tr, tau, tw, fc, fd) / ANIO) + " años"
    r["k26_mtbf_tr05"] = coma(mtbf(0.5e-9, tau, tw, fc, fd) / 60, 0) + " minutos"
    r["k26_factor_etapa"] = potencia(math.exp((1 / fc - sob[-1]) / tau), 0)
    # ¿a qué frecuencia baja de 1000 años el sincronizador de 2 etapas?
    fs = np.linspace(200e6, 2000e6, 20001)
    m = np.array([mtbf(2 * (1 / x - sob[-1]), tau, tw, x, fd) / ANIO for x in fs])
    r["k26_f_1000"] = coma(float(fs[np.argmax(m < 1000)] / 1e6), 0) + " MHz"
    # cruce de dominios
    lat = latencias_pulso()
    r["lat_min"] = coma(float(lat.min()), 2)
    r["lat_max"] = coma(float(lat.max()), 2)
    r["lat_media"] = coma(float(lat.mean()), 2)
    for sep in (1, 2):
        r[f"perdida_sep{sep}"] = coma(100 * perdida_pares(sep, 23_300), 0) + " %"
    r["perdida_teo_sep1"] = coma(100 * (1 - SINC.TA / 23_300), 0) + " %"
    r["perdida_teo_sep2"] = coma(100 * (1 - 2 * SINC.TA / 23_300), 0) + " %"
    p = periodos_envio(SINC.TB)
    r["env_min"] = coma(float(p.min()) / 1000, 0) + " ns"
    r["env_max"] = coma(float(p.max()) / 1000, 0) + " ns"
    r["env_cota_inf"] = coma(SINC.N * (SINC.TA + SINC.TB) / 1000, 1) + " ns"
    r["env_cota_sup"] = coma((SINC.N + 1) * (SINC.TA + SINC.TB) / 1000, 1) + " ns"
    r["env_caudal"] = coma(1e12 / float(p.mean()) / 1e6, 1) + " M palabras/s"
    r["ta_ns"] = coma(SINC.TA / 1000, 1) + " ns"
    r["tb_ns"] = coma(SINC.TB / 1000, 1) + " ns"
    # ejercicios
    a0, a_r, t_ov, t_c = 81, 33, 0.97, 31.3
    so = math.sqrt(a0 * t_c / (a_r * t_ov))
    r["ej1_s"] = coma(so, 2)
    r["ej1_t"] = coma(t_ov + t_c / so, 2) + " ns"
    r["ej1_a"] = coma(a0 + so * a_r, 0)
    r["ej1_termino"] = coma(a_r * t_ov * so, 0)
    for d in (0.0, 0.4):
        k = "0" if d == 0 else "4"
        r[f"ej5_s{k}"] = coma(10 + d - 0.2 - (0.5 + 7.3), 2) + " ns"
        r[f"ej5_f{k}"] = coma(1000 / (0.5 + 7.3 + 0.2 - d), 1) + " MHz"
    r["ej5_hold"] = coma(0.5 + 0.05 - (0.1 + 0.4), 2) + " ns"
    for tr in (1.0, 0.5, 0.2):
        m = mtbf(tr * 1e-9, **GINOSAR)
        r[f"ej6_{str(tr).replace('.', '')}"] = (potencia(m / ANIO) + " años") if m > ANIO else coma(m / 60, 1) + " minutos"
    r["ej6_tr1000"] = coma(GINOSAR["tau"] * math.log(1000 * ANIO * GINOSAR["tw"] * GINOSAR["fc"] * GINOSAR["fd"])
                           * 1e12, 0) + " ps"
    t_ov_e, t_c_e = 0.97, 31.3
    filas = []
    for S in range(1, 9):
        T = t_ov_e + t_c_e / S
        filas.append((S, 1000 / T, (S + 1) * T))
        r[f"ej7_f{S}"] = coma(1000 / T, 1) + " MHz"
        r[f"ej7_l{S}"] = coma((S + 1) * T, 1) + " ns"
    r["ej7_smin"] = str(next(S for S, f, _ in filas if f >= 100))
    r["ej7_slat"] = str(min(filas, key=lambda x: x[2])[0])
    for fc in (500e6, 800e6):
        for n in (2, 3, 4):
            r[f"ej8_{int(fc / 1e6)}_n{n}"] = potencia(mtbf(n * (1 / fc - 0.76e-9), 52.9e-12, 26.3e-15, fc, 10e6)
                                                      / ANIO) + " años"
    r["ej8_tr_500"] = coma(2 * (1 / 500e6 - 0.76e-9) * 1e9, 2) + " ns"
    r["ej8_tr_800"] = coma(2 * (1 / 800e6 - 0.76e-9) * 1e9, 2) + " ns"
    r["ej8_n800"] = str(next(n for n in range(1, 10) if mtbf(n * (1 / 800e6 - 0.76e-9), 52.9e-12, 26.3e-15, 800e6,
                                                               10e6) / ANIO > 1000))
    for k in (4, 6):
        L = math.ceil(math.log(64) / math.log(k) - 1e-12)
        r[f"ej12_l{k}"] = str(L)
        r[f"ej12_t{k}"] = coma(0.6 * L, 1) + " ns"
        r[f"ej12_f{k}"] = coma(1000 / (0.6 * L + 0.8), 0) + " MHz"
    e10 = evidencia("03-e10-horner-8")["sintesis"]
    r["e10_fmax_ecp5"] = coma(e10["ecp5"]["fmax_mhz"], 0) + " MHz"
    r["e10_pred_ecp5"] = coma(1000 / periodo(8, *ajuste_segmentos("ecp5")), 0) + " MHz"
    r["e10_wns_kria"] = coma(e10["kria"]["wns_ns"], 3) + " ns"
    r["e10_fmax_kria"] = coma(e10["kria"]["fmax_mhz"], 0) + " MHz"
    r["e10_ff_ecp5"] = coma(e10["ecp5"]["recursos"]["ff"])
    r["e10_ff_kria"] = coma(e10["kria"]["recursos"]["ff"])
    e9 = evidencia("03-e9-sincronizador-3")["sintesis"]
    r["e9_ff_ecp5"] = coma(e9["ecp5"]["recursos"]["ff"])
    ev = evidencia("03b-sincronizador")["sintesis"]
    for fam, s in ev.items():
        if "recursos" in s:
            for rec, v in s["recursos"].items():
                r[f"{rec}_b_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
