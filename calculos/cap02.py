"""Cifras del capítulo 2 (Por dentro: LUT, biestables, acarreo, BRAM, DSP, E/S y relojes): {=cap02.clave}.

Todo sale de aquí: de las medidas de síntesis de calculos/cap02_medidas.py (evidencia/02-medidas.json, yosys y
nextpnr), de la evidencia del banco de hdl/02a-mac y hdl/02b-ram, de los modelos o de NumPy. Las funciones de
este módulo las usan también figuras/02_graficas.py y figuras/02_figuras.py.

Uso: python calculos/cap02.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
EVIDENCIA = REPO / "evidencia"
MEDIDAS = json.loads((EVIDENCIA / "02-medidas.json").read_text(encoding="utf-8"))


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MAC = _modelo("02a-mac")


def evidencia(d):
    return json.loads((EVIDENCIA / f"{d}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def cientifico(v, dec=1):
    e = int(math.floor(math.log10(abs(v))))
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    return f"{coma(v / 10 ** e, dec)} · 10{str(e).translate(sup)}"


# ---------------------------------------------------------------- la LUT
# f(x) = x₀ ⊕ x₁ ⊕ x₂ ⊕ x₃ (paridad): la tabla que dibuja la figura de la celda
TABLA_EJEMPLO = [bin(i).count("1") & 1 for i in range(16)]


def funciones(k):
    return 2 ** (2 ** k)


def cota_shannon(n, k):
    """LUT de k entradas de la construcción de Shannon: 2^(n-k) cofactores y un árbol de 2^(n-k) - 1
    multiplexores 2:1, uno por LUT (vale para k ≥ 3)."""
    return 1 if n <= k else 2 ** (n - k + 1) - 1


def cota_inferior(n, k):
    """Menor L con L·(2^k + k·log2(n + L)) ≥ 2^n: con menos LUT no hay circuitos distintos para todas
    las funciones de n entradas (conteo de Shannon, 1949)."""
    if n <= k:
        return 1
    L = 1
    while L * (2 ** k + k * math.log2(n + L)) < 2 ** n:
        L += 1
    return L


def luts_medidas(fam):
    m = MEDIDAS["luts"][fam]
    return {int(n): float(np.mean(v)) for n, v in m.items()}


# ---------------------------------------------------------------- acarreo
def suma_medida(fam):
    m = MEDIDAS["suma"][fam]
    ns = sorted(int(n) for n in m if m[n]["fmax_mhz"])
    return np.array(ns), np.array([m[str(n)]["fmax_mhz"] for n in ns])


def ajuste_acarreo(fam, desde=8):
    """Recta del periodo mínimo: 1/f = t0 + N·tc (ns), por mínimos cuadrados desde N = desde."""
    ns, f = suma_medida(fam)
    sel = ns >= desde
    tc, t0 = np.polyfit(ns[sel], 1000 / f[sel], 1)
    return float(t0), float(tc)


def gp(a, b, n=8):
    """Bits de a, b, g = a·b, p = a ⊕ b, acarreos c (c₀ = 0) y suma, del bit 0 al n-1."""
    A = [(a >> i) & 1 for i in range(n)]
    B = [(b >> i) & 1 for i in range(n)]
    g = [x & y for x, y in zip(A, B)]
    p = [x ^ y for x, y in zip(A, B)]
    c = [0]
    for i in range(n):
        c.append(g[i] | (p[i] & c[i]))
    s = [p[i] ^ c[i] for i in range(n)]
    return A, B, g, p, c, s


def cadena_mas_larga(a, b, n):
    """Mayor número de bits con p = 1 que cruza un acarreo nacido en un bit con g = 1 (la m de la ecuación)."""
    _, _, g, p, _, _ = gp(a, b, n)
    mejor, actual = 0, -1
    for i in range(n):
        if g[i]:
            actual = 0
        elif p[i] and actual >= 0:
            actual += 1
        else:
            actual = -1
        mejor = max(mejor, actual)
    return mejor


def cadenas(ns=(4, 8, 16, 32, 64, 128, 256, 512, 1024), muestras=4000, semilla=2):
    rng = np.random.default_rng(semilla)
    r = {}
    for n in ns:
        v = []
        for _ in range(muestras):
            a = int.from_bytes(rng.bytes((n + 7) // 8), "little") & ((1 << n) - 1)
            b = int.from_bytes(rng.bytes((n + 7) // 8), "little") & ((1 << n) - 1)
            v.append(cadena_mas_larga(a, b, n))
        r[n] = np.array(v)
    return r


# ---------------------------------------------------------------- memorias
# (profundidad, anchura) de cada configuración de un bloque: iCE40 SB_RAM40_4K (TN1250) y de 18 kbit (ECP5 DP16KD
# en pseudo doble puerto, AMD RAMB18E2 en SDP y Gowin BSRAM)
CONFIG_ICE40 = [(256, 16), (512, 8), (1024, 4), (2048, 2)]
CONFIG_18K = [(16384, 1), (8192, 2), (4096, 4), (2048, 9), (1024, 18), (512, 36)]


def bloques(d, w, config):
    return min(math.ceil(d / dj) * math.ceil(w / wj) for dj, wj in config)


def eficiencia(d, w, config, capacidad):
    return d * w / (bloques(d, w, config) * capacidad)


def lut_distribuida(d, w, k=6):
    """LUT de memoria de una RAM distribuida: cada LUT de k entradas guarda 2^k × 1 bits."""
    return w * math.ceil(d / 2 ** k)


# ---------------------------------------------------------------- DSP
def n_dsp(w, a, b):
    """Bloques a × b con signo para un producto W × W con signo: el operando se parte en trozos sin signo de
    a − 1 (o b − 1) bits y un trozo alto con signo."""
    return math.ceil((w - 1) / (a - 1)) * math.ceil((w - 1) / (b - 1))


def ajuste_cuadratico():
    m = MEDIDAS["mult"]["ecp5_sin_dsp"]
    ws = np.array(sorted(int(w) for w in m))
    lut = np.array([m[str(w)]["lut"] for w in ws])
    return float(np.sum(lut * ws ** 2) / np.sum(ws ** 4))


def m_max(wacc, wa, wb):
    """Productos de peor caso, (−2^(wa−1))·(−2^(wb−1)) = 2^(wa+wb−2), que caben en un acumulador con signo."""
    return ((1 << (wacc - 1)) - 1) // (1 << (wa + wb - 2))


# ---------------------------------------------------------------- PLL
# Rangos de cada PLL (hoja de datos de cada fabricante; ver el capítulo): divisor de entrada D, multiplicador M
# (divisor de realimentación), divisor de salida O, ventana del VCO y del comparador de fase (PFD), en MHz.
PLL = {
    "ecp5": {"nombre": "ECP5 EHXPLLL, entrada de 25 MHz", "fin": 25.0, "D": range(1, 129), "M": range(1, 81),
             "O": range(1, 129), "vco": (400.0, 800.0), "pfd": (3.125, 400.0)},
    "gowin": {"nombre": "Gowin rPLL (GW2A), entrada de 27 MHz", "fin": 27.0, "D": range(1, 65),
              "M": range(1, 65), "O": range(2, 129, 2), "vco": (500.0, 1250.0), "pfd": (3.0, 500.0)},
}


def mejor_pll(nombre, objetivo):
    """(error relativo, D, M, O, f_vco) de la combinación que más se acerca a `objetivo` MHz.
    Modelo común: f_vco = f_in·M·O/D y f_out = f_in·M/D (la realimentación sale de la salida)."""
    p = PLL[nombre]
    mejor = (1.0, None, None, None, None)
    for d in p["D"]:
        pfd = p["fin"] / d
        if not p["pfd"][0] <= pfd <= p["pfd"][1]:
            continue
        for m in p["M"]:
            fout = pfd * m
            for o in p["O"]:
                vco = fout * o
                if p["vco"][0] <= vco <= p["vco"][1]:
                    e = (fout - objetivo) / objetivo
                    if abs(e) < abs(mejor[0]):
                        mejor = (e, d, m, o, vco)
                    break   # con este D y este M, f_out no depende de O: basta un O válido
    return mejor


# ---------------------------------------------------------------- E/S
def reflexion(zl, z0):
    return (zl - z0) / (zl + z0)


def escalon_linea(zs, z0, zl, ciclos=6):
    """Tensión en el receptor tras cada ida y vuelta de un escalón de 1 V (diagrama de rebotes)."""
    gs, gl = reflexion(zs, z0), reflexion(zl, z0)
    v = z0 / (zs + z0)
    out, total, onda = [], 0.0, v
    for _ in range(ciclos):
        total += onda * (1 + gl)
        out.append(total)
        onda *= gl * gs
    return out


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # LUT
    r["f2"] = coma(funciones(2))
    r["f4"] = coma(funciones(4))
    r["f6"] = cientifico(funciones(6), 2)
    r["f5"] = cientifico(funciones(5), 2)
    li, lx = luts_medidas("ice40"), luts_medidas("xilinx")
    for n in (6, 8, 10):
        r[f"lut_ice40_n{n}"] = coma(li[n], 1)
        r[f"lut_xilinx_n{n}"] = coma(lx[n], 1)
        r[f"shannon_k4_n{n}"] = coma(cota_shannon(n, 4))
        r[f"shannon_k6_n{n}"] = coma(cota_shannon(n, 6))
        r[f"conteo_k4_n{n}"] = coma(cota_inferior(n, 4))
        r[f"conteo_k6_n{n}"] = coma(cota_inferior(n, 6))
    r["ratio_ice40_n10"] = coma(li[10] / cota_shannon(10, 4), 2)
    r["crece_ice40"] = coma(float(np.mean([li[n + 1] / li[n] for n in range(6, 10)])), 2)
    mx = {int(n): float(np.mean(v)) for n, v in MEDIDAS["luts"]["xilinx_muxf"].items()}
    r["muxf_n8"] = coma(mx[8], 0)
    r["conteo_k4_n16"] = coma(cota_inferior(16, 4))
    r["shannon_k4_n16"] = coma(cota_shannon(16, 4))
    # acarreo
    for fam in ("ice40", "ecp5", "gowin"):
        t0, tc = ajuste_acarreo(fam)
        r[f"t0_{fam}"] = coma(t0, 2) + " ns"
        r[f"tc_{fam}"] = coma(tc * 1000, 0) + " ps"
        ns, f = suma_medida(fam)
        for n, v in zip(ns, f):
            r[f"suma_{fam}_{n}"] = coma(v, 0) + " MHz"
        rec = MEDIDAS["suma"][fam]["32"]["recursos"]
        r[f"suma32_lut_{fam}"] = coma(rec["lut"])
        r[f"suma32_carry_{fam}"] = coma(rec["acarreo"])
    a, b = 0b01101011, 0b00110101
    r["gp_a"], r["gp_b"], r["gp_s"] = f"{a:08b}", f"{b:08b}", f"{(a + b) & 0xFF:08b}"
    r["gp_a_dec"], r["gp_b_dec"], r["gp_s_dec"] = str(a), str(b), str(a + b)
    r["gp_cadena"] = str(cadena_mas_larga(a, b, 8))
    cad = cadenas()
    for n in (32, 64, 1024):
        r[f"cadena_media_{n}"] = coma(float(cad[n].mean()), 1)
        r[f"cadena_log_{n}"] = coma(math.log2(n) - 2, 0)
    r["cadena_max_64"] = coma(int(cad[64].max()))
    # memorias
    for w in (16, 18, 20, 36):
        r[f"bloques_ice40_w{w}"] = coma(bloques(1024, w, CONFIG_ICE40))
        r[f"bloques_18k_w{w}"] = coma(bloques(1024, w, CONFIG_18K))
        r[f"efic_18k_w{w}"] = coma(100 * eficiencia(1024, w, CONFIG_18K, 18432), 0) + " %"
    r["efic_18k_w20"] = coma(100 * eficiencia(1024, 20, CONFIG_18K, 18432), 0) + " %"
    mm = MEDIDAS["mem"]
    for fam in ("ice40", "ecp5", "gowin", "xilinx"):
        for w in (16, 20, 36):
            r[f"mem_{fam}_w{w}"] = coma(mm[fam][str(w)]["bram"])
    if "dist" in MEDIDAS:
        dd = MEDIDAS["dist"]
        for d in (64, 256, 1024):
            r[f"dist_lut_{d}"] = coma(dd[str(d)]["lut_ram"] + dd[str(d)]["lut_logica"])
            r[f"dist_formula_{d}"] = coma(lut_distribuida(d, 16))
    # DSP
    m = MEDIDAS["mult"]
    for fam in ("ice40", "ecp5", "gowin", "xilinx"):
        for w in (16, 18, 24, 32, 48):
            if str(w) in m[fam]:
                r[f"dsp_{fam}_w{w}"] = coma(m[fam][str(w)]["dsp"])
    c = ajuste_cuadratico()
    r["blando_c"] = coma(c, 2)
    for w in (8, 16, 32):
        r[f"blando_w{w}"] = coma(m["ecp5_sin_dsp"][str(w)]["lut"])
    r["mmax_40"] = coma(m_max(40, 16, 16))
    r["mmax_48_27"] = coma(m_max(48, 27, 18))
    r["mmax_48_18"] = coma(m_max(48, 18, 18))
    r["mmax_32_16"] = coma(m_max(32, 16, 16))
    r["guarda_40"] = str(40 - 32)
    # PLL
    for nombre, objs in (("ecp5", (100, 148.5, 74.25)), ("gowin", (100, 148.5, 74.25))):
        for f in objs:
            e, d, mm_, o, vco = mejor_pll(nombre, f)
            clave = f"pll_{nombre}_{str(f).replace('.', '_')}"
            p = PLL[nombre]
            r[clave] = (f"D = {d}, M = {mm_}, O = {o}: {coma(p['fin'] * mm_ / d, 4)} MHz "
                        f"(VCO a {coma(vco, 1)} MHz)")
            r[clave + "_err"] = coma(e * 1e6, 0) + " ppm" if e else "0 ppm"
    # E/S
    r["gamma_abierta"] = coma(reflexion(1e12, 100.0), 2)
    r["gamma_150"] = coma(reflexion(150.0, 100.0), 2)
    r["gamma_50"] = coma(reflexion(50.0, 100.0), 2)
    r["dvi_min"] = coma(25 * 10) + " Mb/s"
    r["dvi_max"] = coma(165 * 10 / 1000, 2) + " Gb/s"
    # diseños: síntesis del banco
    for d, nom in (("02a-mac", "a"), ("02b-ram", "b")):
        ev = evidencia(d)["sintesis"]
        for fam, s in ev.items():
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if s.get("fmax_mhz") and fam != "kria":
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
        k = ev.get("kria", {})
        r[f"objetivo_{nom}_kria"] = coma(k.get("objetivo_mhz", 0)) + " MHz"
        if k.get("wns_ns") is not None:
            r[f"wns_{nom}_kria"] = coma(k["wns_ns"], 2) + " ns"
        if k.get("wpws_ns") is not None:
            r[f"wpws_{nom}_kria"] = coma(k["wpws_ns"], 2) + " ns"
    ea = evidencia("02a-mac")["sintesis"]
    r["gmacs_kria"] = coma(1248 * ea["kria"]["objetivo_mhz"] / 1000, 0)
    r["mac_ff_kria"] = coma(ea["kria"]["recursos"]["ff"])
    r["mac_ff_ecp5"] = coma(ea["ecp5"]["recursos"]["ff"])
    r["mac_ejemplo"] = str(MAC.mac([(1, 1, 3, 2), (1, 0, -1, 5), (1, 0, 4, 4), (1, 0, 2, -3)])[-1][0])
    # ejercicios
    dep = lambda k: sum((-1) ** (k - j) * math.comb(k, j) * 2 ** (2 ** j) for j in range(k + 1))
    r["ej1_k2"] = coma(dep(2))
    r["ej1_k4"] = coma(dep(4))
    r["ej1_frac"] = coma(100 * dep(4) / funciones(4), 1) + " %"
    hojas = 2 ** (10 - 6)
    arbol, x = 0, hojas
    while x > 1:
        x = math.ceil(x / 4)
        arbol += x
    r["ej2_hojas"], r["ej2_arbol"], r["ej2_lut6"] = str(hojas), str(arbol), str(hojas + arbol)
    r["ej3_l"] = coma(cota_inferior(10, 4))
    r["ej4_s"] = coma(0b01101011 + 0b00110101)
    r["ej4_s_bin"] = f"{(0b01101011 + 0b00110101) & 0xFF:08b}"
    r["cadena_media_32"] = coma(float(cad[32].mean()), 1)
    for fam in ("ice40", "ecp5"):
        t0, tc = ajuste_acarreo(fam)
        r[f"ej5_{fam}_48"] = coma(1000 / (t0 + 48 * tc), 0) + " MHz"
        r[f"ej5_{fam}_24"] = coma(1000 / (t0 + 24 * tc), 0) + " MHz"
    r["ej6_18k_4"] = coma(math.ceil(3000 / 4096) * math.ceil(8 / 4))
    r["ej6_18k_9"] = coma(math.ceil(3000 / 2048) * math.ceil(8 / 9))
    r["ej6_ice40"] = coma(bloques(3000, 8, CONFIG_ICE40))
    r["ej6_dist"] = coma(lut_distribuida(3000, 8))
    r["ej7_20_ecp5"] = coma(64 * math.ceil(19 / 17) * math.ceil(17 / 17))
    r["ej7_20_amd"] = coma(64 * math.ceil(19 / 26) * math.ceil(17 / 17))
    r["ej7_acc"] = str(next(w for w in range(36, 60) if m_max(w, 18, 18) >= 64))
    r["ej7_mmax_41"] = coma(m_max(41, 18, 18))
    e, d, mm_, o, vco = mejor_pll("ecp5", 74.25)
    r["ej8_25"] = f"M = {mm_}, D = {d}, O = {o}"
    r["ej8_25_f"] = coma(25 * mm_ / d, 4) + " MHz"
    r["ej8_25_vco"] = coma(vco, 1) + " MHz"
    r["ej8_25_err"] = coma(e * 1e6, 0) + " ppm"
    r["ej8_25_pix"] = coma(abs(e) * 74.25e6, 0)
    r["ej8_27_vco"] = coma(74.25 * 8, 0) + " MHz"
    v = escalon_linea(10.0, 100.0, 50.0, 40)
    r["ej9_gamma"] = coma(reflexion(50.0, 100.0), 3)
    r["ej9_gs"] = coma(reflexion(10.0, 100.0), 3)
    r["ej9_v0"] = coma(100 / 110, 3) + " V"
    r["ej9_v1"] = coma(v[0], 3) + " V"
    r["ej9_v2"] = coma(v[1], 3) + " V"
    r["ej9_vinf"] = coma(v[-1], 3) + " V"
    r["ej10_mmax"] = coma(m_max(48, 18, 18))
    for d, nom in (("02-e10-mac48", "e10"), ("02-e11-ram-lat1", "e11")):
        try:
            ev = evidencia(d)["sintesis"]
        except FileNotFoundError:
            continue
        for fam in ("ice40", "ecp5", "gowin", "kria"):
            s = ev.get(fam, {})
            if s.get("fmax_mhz") and fam != "kria":
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            if fam == "kria" and s.get("wns_ns") is not None:
                r[f"wns_{nom}_kria"] = coma(s["wns_ns"], 2) + " ns"
            for rec, val in s.get("recursos", {}).items():
                r[f"{rec}_{nom}_{fam}"] = coma(val) if isinstance(val, int) else coma(val, 1)
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
