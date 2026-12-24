"""Cifras del capítulo 6 (El flujo de diseño): {=cap06.clave}.

Salen de la evidencia del banco (evidencia/06a-barrido.json, 06b-contador.json), de las construcciones por placa
de hdl/06a-barrido/placas/construir.py (evidencia/06a-placas.json, 06b-anchos.json y los extractos de los informes
en evidencia/caminos/06a-*.txt), y de un colocador de juguete por recocido simulado que está aquí mismo.
Las funciones de este módulo las usan también figuras/06_graficas.py y figuras/06_figuras.py.

Uso: python calculos/cap06.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import json
import math
import re
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"
PLACAS_DIR = REPO / "hdl" / "06a-barrido" / "placas"


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def leer(nombre):
    return json.loads((EVID / nombre).read_text(encoding="utf-8"))


# ---------------------------------------------------------------- colocación por recocido (juguete)
def red_juguete(n=16, extra=8, semilla=6):
    """n celdas en cadena (n − 1 redes de dos patillas) y `extra` redes de tres patillas al azar."""
    rng = np.random.default_rng(semilla)
    redes = [(i, i + 1) for i in range(n - 1)]
    for _ in range(extra):
        redes.append(tuple(int(x) for x in rng.choice(n, 3, replace=False)))
    return redes


def hpwl(pos, redes):
    """Longitud de semiperímetro: por red, ancho más alto de la caja que encierra sus patillas."""
    t = 0
    for r in redes:
        xs = [pos[c][0] for c in r]
        ys = [pos[c][1] for c in r]
        t += (max(xs) - min(xs)) + (max(ys) - min(ys))
    return t


def recocido(n=16, lado=6, t0=4.0, alfa=0.97, movs=120, pasos=150, semilla=6, voraz=False):
    """Colocador de juguete: intercambia dos posiciones de una rejilla lado × lado y acepta con Metropolis.
    voraz=True acepta solo lo que no empeora (T = 0). Devuelve (historia de coste, historia de T, pos final)."""
    rng = np.random.default_rng(semilla)
    redes = red_juguete(n)
    sitios = [(x, y) for x in range(lado) for y in range(lado)]
    orden = rng.permutation(len(sitios))
    ocup = {sitios[k]: (i if i < n else None) for i, k in enumerate(orden)}
    pos = {c: s for s, c in ocup.items() if c is not None}
    coste = hpwl(pos, redes)
    hist_c, hist_t, T = [coste], [t0], t0
    for _ in range(pasos):
        for _ in range(movs):
            a, b = rng.choice(len(sitios), 2, replace=False)
            sa, sb = sitios[a], sitios[b]
            ca, cb = ocup[sa], ocup[sb]
            if ca is None and cb is None:
                continue
            nueva = dict(pos)
            if ca is not None:
                nueva[ca] = sb
            if cb is not None:
                nueva[cb] = sa
            d = hpwl(nueva, redes) - coste
            if d <= 0 or (not voraz and rng.random() < math.exp(-d / T)):
                pos, coste = nueva, coste + d
                ocup[sa], ocup[sb] = cb, ca
        T *= alfa
        hist_c.append(coste)
        hist_t.append(T)
    return np.array(hist_c), np.array(hist_t), pos


def recocido_resumen():
    c, t, _ = recocido()
    cv, _, _ = recocido(voraz=True)
    return {"inicial": int(c[0]), "final": int(c[-1]), "voraz": int(cv[-1]), "t_final": float(t[-1]),
            "minimo_cadena": 15}


# ---------------------------------------------------------------- divisor y antirrebote por placa
PASO_S, REBOTE_S = 0.1, 0.02   # paso del barrido y tiempo mínimo de antirrebote
RELOJES = {"tang_nano_20k": 27e6, "icebreaker": 12e6, "colorlight_i5": 25e6, "kv260": 100e6}


def divisor(f):
    div = round(f * PASO_S)
    return div, math.ceil(math.log2(div))


def bits_rebote(f):
    return math.ceil(math.log2(f * REBOTE_S))


def parametros_top(placa):
    """DIV y M escritos en placas/top_<placa>.v, para comprobar que coinciden con el cálculo."""
    t = (PLACAS_DIR / f"top_{placa}.v").read_text(encoding="utf-8")
    return int(re.search(r"\.DIV\((\d+)\)", t).group(1)), int(re.search(r"\.M\((\d+)\)", t).group(1))


# ---------------------------------------------------------------- acarreo: Fmax frente a W
def ajuste_acarreo():
    """Ajuste por mínimos cuadrados de 1/Fmax = t0 + W·tc en cada familia (evidencia/06b-anchos.json)."""
    a = leer("06b-anchos.json")["anchos"]
    ws = sorted(int(w) for w in a)
    r = {}
    for fam in ("ice40", "ecp5", "gowin"):
        pts = [(w, a[str(w)][fam]["fmax_mhz"]) for w in ws if a[str(w)][fam].get("fmax_mhz")]
        x = np.array([p[0] for p in pts], float)
        y = 1e3 / np.array([p[1] for p in pts], float)     # ns
        tc, t0 = np.polyfit(x, y, 1)
        pred = t0 + tc * x
        r2 = 1 - np.sum((y - pred) ** 2) / np.sum((y - y.mean()) ** 2)
        r[fam] = {"w": x, "t": y, "fmax": np.array([p[1] for p in pts]), "t0": t0, "tc": tc, "r2": r2}
    return r


# ---------------------------------------------------------------- configuración
def t_config(bits, f_hz, ancho=1):
    return bits / (ancho * f_hz)


def cifras():
    r = {}
    rc = recocido_resumen()
    r["rec_inicial"] = coma(rc["inicial"])
    r["rec_final"] = coma(rc["final"])
    r["rec_voraz"] = coma(rc["voraz"])
    r["rec_minimo"] = coma(rc["minimo_cadena"])
    r["rec_alfa"] = coma(0.97, 2)
    r["rec_mejora"] = coma(100 * (rc["voraz"] - rc["final"]) / rc["voraz"], 0) + " %"
    for d in (1, 4):
        for T in (0.5, 2.0):
            r[f"metro_d{d}_t{str(T).replace('.', '')}"] = coma(math.exp(-d / T), 4)
    # divisor y antirrebote
    for placa, f in RELOJES.items():
        div, nb = divisor(f)
        m = bits_rebote(f)
        r[f"div_{placa}"] = coma(div)
        r[f"bits_div_{placa}"] = coma(nb)
        r[f"m_{placa}"] = coma(m)
        r[f"rebote_ms_{placa}"] = coma(1e3 * (1 << m) / f, 1) + " ms"
        r[f"reloj_{placa}"] = coma(f / 1e6, 0) + " MHz"
        if (PLACAS_DIR / f"top_{placa}.v").exists():
            assert parametros_top(placa) == (div, m), f"top_{placa}.v no coincide con el cálculo"
    r["pasos_vuelta"] = coma(2 * (6 - 1))
    r["t_vuelta"] = coma(2 * (6 - 1) * PASO_S, 0) + " s"
    r.update(cifras_ejercicios())
    r.update(cifras_placas())
    r.update(cifras_sintesis())
    if (EVID / "06b-anchos.json").exists():
        r.update(cifras_acarreo())
    return r


def ns(v, dec=2):
    return coma(float(v), dec) + " ns"


def bits_txt(b):
    return coma(b / 1e6, 2) + " Mbit"


def tiempo_txt(t):
    return coma(t * 1e3, 0) + " ms" if t < 1 else coma(t, 1) + " s"


# datos de las notas técnicas de configuración (verificados el 2026-12-19):
# iCE40UP5K: 104 161 bytes (FPGA-TN-02001 v3.5, tabla 9.2); LFE5U-25: 4,45 Mb sin EBR (FPGA-TN-02039 v2.6, tabla 4.1)
HOJA_ICE40_BITS = 104161 * 8
HOJA_ECP5_MBIT = 4.45


def cifras_ejercicios():
    r = {}
    f = 50e6
    div = round(f * 0.25)
    r["ej4_div"] = coma(div)
    r["ej4_bits"] = coma(math.ceil(math.log2(div)))
    m = math.ceil(math.log2(f * 0.010))
    r["ej4_m"] = coma(m)
    r["ej4_t"] = coma(1e3 * (1 << m) / f, 2) + " ms"
    r["ej4_bits1s"] = coma(math.ceil(math.log2(f * 1.0)))
    ev = leer("06a-placas.json")
    for p in ("colorlight_i5", "kv260"):
        b = ev[p]["bits_configuracion"]
        r[f"ej5_jtag_{p}"] = tiempo_txt(t_config(b, 6e6))
        r[f"ej5_qspi_{p}"] = tiempo_txt(t_config(b, 62e6, 4))
    cam = ev["icebreaker"]["camino"]
    log = sum(v for t, v in cam if t == "logic")
    rut = sum(v for t, v in cam if t == "routing")
    r["ej6_logica"] = ns(log)
    r["ej6_rutado"] = ns(rut)
    r["ej6_cq_su"] = ns(sum(v for t, v in cam if t in ("clk-to-q", "setup")))
    txt = (EVID / "caminos" / "06a-icebreaker.txt").read_text()
    total = float(re.findall(r"^\s+setup\s+[\d.]+\s+([\d.]+)", txt, re.M)[-1])
    r["ej6_suma"] = ns(log + rut + sum(v for t, v in cam if t in ("clk-to-q", "setup")))
    r["ej6_t12"] = ns(1e3 / 12)
    r["ej6_t50"] = ns(1e3 / 50, 0)
    r["ej4_ft"] = coma(round(f * 0.010))
    r["ej6_s12"] = ns(1e3 / 12 - total)
    r["ej6_s50"] = ns(1e3 / 50 - total)
    r["ej6_niveles"] = coma(sum(1 for t, _ in cam if t == "logic"))
    r["ej6_niveles_min"] = coma(math.ceil(math.log(bits_rebote(RELOJES["icebreaker"]), 4)))
    if (EVID / "06b-anchos.json").exists():
        aj = ajuste_acarreo()
        for fam in ("ecp5", "ice40"):
            t0, tc = aj[fam]["t0"], aj[fam]["tc"]
            r[f"ej7_f40_{fam}"] = coma(1e3 / (t0 + 40 * tc), 0) + " MHz"
            wmax = int((10 - t0) // tc)
            r[f"ej7_wmax_{fam}"] = coma(wmax)
            r[f"ej7_w2_{fam}"] = coma(2 * wmax)
    a = EVID / "06-e9-contador-seg.json"
    b = EVID / "06b-contador.json"
    if a.exists() and "sintesis" in leer(a.name):
        sa, sb = leer(a.name)["sintesis"], leer(b.name)["sintesis"]
        for fam in ("ice40", "ecp5", "gowin"):
            r[f"ej9_{fam}"] = coma(sa[fam]["fmax_mhz"], 0) + " MHz"
            r[f"ej9_06b_{fam}"] = coma(sb[fam]["fmax_mhz"], 0) + " MHz"
        if "kria" in sa:
            r["ej9_kria"] = ("cumple" if sa["kria"]["cumple"] else "no cumple") + f" a {sa['kria']['objetivo_mhz']} MHz"
    return r


def cifras_placas():
    ev = leer("06a-placas.json")
    r = {}
    for p in ("icebreaker", "colorlight_i5", "tang_nano_20k"):
        e = ev[p]
        r[f"fmax_{p}"] = coma(e["fmax_mhz"], 0) + " MHz"
        r[f"bits_{p}"] = (coma(e["bits_configuracion"]) + " bits" if p == "icebreaker"
                           else bits_txt(e["bits_configuracion"]))
        r[f"seg_{p}"] = coma(sum(e["segundos"].values()), 1) + " s"
        r[f"tcfg_{p}"] = tiempo_txt(t_config(e["bits_configuracion"], 10e6))
        tot = {"clk-to-q": 0, "logic": 0, "routing": 0, "setup": 0}
        for t, v in e["camino"]:
            tot[t] += v
        total = sum(tot.values())
        # el total impreso por nextpnr (la suma de los tramos redondeados puede diferir en 0,01 ns)
        txt = (EVID / "caminos" / f"06a-{p}.txt").read_text()
        r[f"total_{p}"] = ns(float(re.findall(r"^\s+setup\s+[\d.]+\s+([\d.]+)", txt, re.M)[-1]))
        r[f"rutado_{p}"] = ns(tot["routing"])
        r[f"frac_rutado_{p}"] = coma(100 * tot["routing"] / total, 0) + " %"
    ice = ev["icebreaker"]
    tramos = [v for t, v in ice["camino"] if t == "routing"]
    r["tramo_icebreaker"] = ns(max(set(tramos), key=tramos.count))
    r["tramo_largo_icebreaker"] = ns(max(tramos))
    r["lc_icebreaker"] = coma(ice["uso"]["ICESTORM_LC"]["used"])
    r["io_icebreaker"] = coma(ice["uso"]["SB_IO"]["used"])
    cl = ev["colorlight_i5"]["uso"]
    r["comb_colorlight_i5"] = coma(cl["TRELLIS_COMB"]["used"])
    r["ff_colorlight_i5"] = coma(cl["TRELLIS_FF"]["used"])
    r["bits_hoja_ice40"] = coma(HOJA_ICE40_BITS) + " bits"
    r["bits_hoja_ecp5"] = coma(HOJA_ECP5_MBIT, 2) + " Mbit"
    # KV260 con Vivado
    k = ev["kv260"]
    r["bits_kv260"] = bits_txt(k["bits_configuracion"])
    r["tcfg_kv260"] = tiempo_txt(t_config(k["bits_configuracion"], 10e6))
    r["wns_kv260"] = ns(k["wns_ns"], 3)
    r["whs_kv260"] = ns(k["whs_ns"], 3)
    seg = k["segundos"]
    r["seg_kv260"] = coma(k["segundos_total"], 0) + " s"
    r["seg_synth_kv260"] = coma(seg["synth_design"]) + " s"
    r["seg_place_kv260"] = coma(seg["place_design"]) + " s"
    r["seg_bit_kv260"] = coma(seg["write_bitstream"]) + " s"
    util = (EVID / "caminos" / "06a-kv260-util.txt").read_text()

    def uso(nombre, col=1):
        m = re.search(rf"^\|\s*{re.escape(nombre)}\s*\|" + r"\s*([\d.<]+)\s*\|" * 5, util, re.M)
        return m.group(col)
    r["lut_kv260"] = uso("CLB LUTs")
    r["ff_kv260"] = uso("CLB Registers")
    r["ratio_lut_k26"] = coma(round(int(uso("CLB LUTs", 4)) / ice["uso"]["ICESTORM_LC"]["available"]))
    cam = (EVID / "caminos" / "06a-kv260-camino.txt").read_text()
    m = re.search(r"Data Path Delay:\s+([\d.]+)ns\s+\(logic ([\d.]+)ns.*?route ([\d.]+)ns", cam)
    r["datos_kv260"] = ns(m.group(1), 3)
    r["frac_rutado_kv260"] = coma(100 * float(m.group(3)) / float(m.group(1)), 0) + " %"
    r["skew_kv260"] = ns(re.search(r"Clock Path Skew:\s+(-?[\d.]+)ns", cam).group(1), 3)
    r["incert_kv260"] = ns(re.search(r"Clock Uncertainty:\s+(-?[\d.]+)ns", cam).group(1), 3)
    return r


def cifras_sintesis():
    s = leer("06a-barrido.json").get("sintesis", {})
    r = {}
    for fam, clave in (("ice40", "carry_ice40"), ("ecp5", "carry_ecp5"), ("kria", "carry_kria")):
        if fam in s and "recursos" in s[fam]:
            r[clave] = coma(int(s[fam]["recursos"]["acarreo"]))
    return r


def cifras_acarreo():
    aj = ajuste_acarreo()
    a = leer("06b-anchos.json")["anchos"]
    r = {}
    for fam, f in aj.items():
        r[f"t0_{fam}"] = ns(f["t0"])
        r[f"tc_{fam}"] = coma(f["tc"] * 1e3, 0) + " ps"
        r[f"r2_{fam}"] = coma(f["r2"], 3)
        r[f"fmax32_{fam}"] = coma(a["32"][fam]["fmax_mhz"], 0) + " MHz"
    # K26: Vivado con objetivo de 500 MHz; la holgura no mide la cadena (manda el ancho de pulso mínimo)
    wns = [a[w]["kria"]["wns_ns"] for w in a]
    assert all(x is not None and x >= 0 for x in wns)
    r["kria_objetivo"] = "500 MHz"
    r["kria_wmax"] = coma(max(int(w) for w in a))
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
