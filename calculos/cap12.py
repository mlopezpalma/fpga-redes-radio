"""Cifras del capítulo 12 (Placas de aficionado y cómo elegir): {=cap12.clave}.

Salen de investigacion/placas.json (precios, recursos y lo que queda por verificar, con su fecha de consulta), de la
evidencia del banco (evidencia/*.json: recursos de cada diseño del libro en cada familia), del barrido de ocupación
de 12a-carga (evidencia/12a-ocupacion.json), de su construcción en tres placas (evidencia/12a-placas.json) y de su
modelo (hdl/12a-carga/modelo.py). Ningún precio se escribe aquí: se leen del JSON.
Las funciones de este módulo las usan también figuras/12_graficas.py y figuras/12_figuras.py.

Uso: python calculos/cap12.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import re
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"
sys.path.insert(0, str(REPO))
from calculos import placas as PL  # noqa: E402

PLACAS = json.loads(PL.PLACAS.read_text(encoding="utf-8"))
IVA = 0.21   # tipo general del IVA en España (AEAT, «Tipos impositivos en el IVA», consultado el 19-12-2026)
# Datos de norma y de guía de usuario (consultados el 19-12-2026): USB 2.0, apartado 7.2.1 (unidad de carga de
# 100 mA, puerto de alta potencia de cinco unidades); Digilent Pmod Interface Specification (28-10-2020): un
# módulo no debe suponer más de unos 100 mA; AMD UG1089 v1.4: la KV260 pide un adaptador de 12 V y 3 A que no
# viene en el kit; Reglamento (UE) 2026/382: derecho de aduana temporal de 3 € por artículo en los envíos de
# bajo valor desde el 1-7-2026.
USB_UNIDAD_MA, USB_UNIDADES, USB_V = 100, 5, 5
PMOD_MA, KV260_V, KV260_A, ADUANA_EUR = 100, 12, 3, 3
# Recursos de placas.json corregidos o completados con la hoja de datos del chip (consultadas el 19-12-2026):
# Gowin DS117 v3.2.7, tabla 1-1 (GW1NR-9: 20 multiplicadores de 18 × 18; placas.json da 0) y AMD DS987 v1.6,
# tabla 1 (K26: 144 BRAM de 36 kbit). Las placas de VERIFICADO tienen sus recursos confirmados en la hoja de
# datos: FPGA-DS-02008 v2.4 (UP5K), DS117 (GW1NR-9), DS226 v2.7.1 (GW2AR-18), FPGA-DS-02012 v3.4 (LFE5U-25F),
# DS987 (K26).
K26_LUT6, UP5K_EBR = 117120, 30   # DS987 v1.6, tabla 1; FPGA-DS-02008 v2.4, tabla 2.1
HOJA_TABLA = {"tang_nano_9k": {"dsp": 20}, "kv260": {"bram": 144 * 36}, "kr260": {"bram": 144 * 36}}
VERIFICADO = {"icebreaker", "tang_nano_9k", "tang_nano_20k", "colorlight_i5", "kv260", "kr260"}


def _modelo():
    spec = importlib.util.spec_from_file_location("modelo_12a", REPO / "hdl" / "12a-carga" / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MODELO = _modelo()


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def usd(v):
    return f"{coma(v, 0 if v >= 100 else 2)} USD"


# ---------------------------------------------------------------- placas
# placas de la tabla del capítulo: alias de calculos/placas.py → nombre corto
TABLA = [("icesugar_nano", "iCESugar-nano"), ("icebreaker", "iCEBreaker"), ("colorlight_5a75b", "Colorlight 5A-75B"),
         ("colorlight_i5", "Colorlight i5"), ("ulx3s", "ULX3S 85F"), ("orangecrab", "OrangeCrab"),
         ("tang_nano_9k", "Tang Nano 9K"), ("tang_nano_20k", "Tang Nano 20K"), ("tang_primer_25k", "Tang Primer 25K"),
         ("tang_mega_138k", "Tang Mega 138K"), ("cyclone_iv", "Cyclone IV EP4CE6"), ("de10_lite", "DE10-Lite"),
         ("de10_nano", "DE10-Nano"), ("ebaz4205", "EBAZ4205"), ("pynq_z2", "PYNQ-Z2"), ("basys3", "Basys 3"),
         ("arty_a7", "Arty A7-100T"), ("kv260", "Kria KV260"), ("kr260", "Kria KR260"), ("xyloni", "Efinix Xyloni"),
         ("gatemate", "GateMate A1 EVB"), ("polarfire_disco", "PolarFire SoC Discovery"), ("pluto", "ADALM-PLUTO")]


def placa(alias):
    busca = PL.ALIAS[alias]
    return next(p for p in PLACAS if busca.lower() in p["placa"].lower())


def falta(p):
    """Qué datos de la placa siguen sin verificar según placas.json: «precio», «recursos», los dos o nada."""
    v = " ".join(p.get("campos_a_verificar") or []).lower()
    texto = (p.get("fpga") or "") + " " + (p.get("notas") or "")
    precio = p.get("precio") is None or "precio" in v or "todo" in v or "sin verificar" in (p.get("tienda") or "")
    recursos = bool(re.search(r"\blc\b|dsp|bram|specs|todo|fpga|lut", v)) or "de memoria" in texto
    return precio, recursos


def tabla():
    filas = []
    for a, corto in TABLA:
        p = placa(a)
        pr, re_ = falta(p)
        re_ = re_ and a not in VERIFICADO
        filas.append({"alias": a, "nombre": corto, "fabricante": p["fabricante_fpga"],
                      "fpga": re.sub(r"\s*\(.*?\)", "", p["fpga"]).split(" + ")[0].strip(),
                      "celdas": p.get("celdas_logicas_o_LUT"), "dsp": p.get("dsp"), "bram": p.get("bram_kbit"),
                      "precio": p.get("precio"), "moneda": p.get("moneda"), "falta_precio": pr, "falta_recursos": re_})
        filas[-1].update(HOJA_TABLA.get(a, {}))
    return filas


def coste_klut(f):
    """{eq:coste}: precio por cada mil celdas lógicas o LUT."""
    return f["precio"] / (f["celdas"] / 1000)


def comparables():
    """Placas en USD con precio y celdas: las que entran en el coste por recurso y en el frente de Pareto."""
    return [f for f in tabla() if f["precio"] and f["celdas"] and f["moneda"] == "USD"]


def pareto(filas):
    """{eq:pareto}: las que ninguna otra domina (más barata o igual y con más celdas o igual, una de las dos estricta)."""
    def domina(a, b):
        return (a["precio"] <= b["precio"] and a["celdas"] >= b["celdas"]
                and (a["precio"] < b["precio"] or a["celdas"] > b["celdas"]))
    return [f for f in filas if not any(domina(g, f) for g in filas if g is not f)]


# ---------------------------------------------------------------- LUT de 4 frente a LUT de 6
def relacion_lut(minimo=20):
    """Por diseño del libro: LUT de la iCE40 (yosys) frente a LUT del K26 (Vivado, rutado), con al menos `minimo`."""
    pares = []
    for f in sorted(EVID.glob("[0-9][0-9][a-z]-*.json")):
        s = json.loads(f.read_text()).get("sintesis", {})
        i, k = s.get("ice40", {}), s.get("kria", {})
        if "recursos" in i and "recursos" in k and k["recursos"]["lut"] >= minimo:
            pares.append((f.stem, i["recursos"]["lut"], k["recursos"]["lut"]))
    return pares


# ---------------------------------------------------------------- ocupación de los diseños en las placas
# Capacidad de las placas de cadena abierta: familia del banco cuyos recursos valen para ella, y LUT, FF y DSP.
# Donde placas.json no da el dato, o lo da sin verificar, vale la hoja de datos del chip (consultadas el
# 19-12-2026): Lattice FPGA-DS-02008 v2.4 (iCE40 UP5K: 5280 celdas con LUT y FF, 8 DSP); Gowin DS117 v3.2.7
# (GW1NR-9: 8640 LUT4, 6480 FF, 20 multiplicadores 18×18) y DS226 v2.7.1 (GW2AR-18: 20 736 LUT4, 15 552 FF,
# 48 multiplicadores); Lattice FPGA-DS-02012 v3.4 (LFE5U-25F: 24 k LUT, 28 multiplicadores; una rebanada
# de la ECP5 tiene tantos FF como LUT). La iCE40 LP1K y la ECP5 85F, con los datos de placas.json.
HOJA = {"icebreaker": (5280, 5280, 8), "tang_nano_9k": (8640, 6480, 20), "tang_nano_20k": (20736, 15552, 48)}
CAPACIDAD = [("icesugar_nano", "ice40"), ("icebreaker", "ice40"), ("tang_nano_9k", "gowin"),
             ("tang_nano_20k", "gowin"), ("colorlight_i5", "ecp5"), ("ulx3s", "ecp5")]
DISENOS = ["01a-contador-led", "02a-mac", "04a-coma-fija", "05c-fifo-asincrona", "06a-barrido", "07a-suma-ventana",
           "12a-carga", "43a-nco", "43b-cordic"]


def capacidad(alias):
    if alias in HOJA:
        return HOJA[alias]
    p = placa(alias)
    n = p["celdas_logicas_o_LUT"]
    return n, n, p.get("dsp") or 0


def recursos(diseno, fam):
    s = json.loads((EVID / f"{diseno}.json").read_text())["sintesis"][fam]["recursos"]
    return s


def logica(r, fam):
    """Posiciones de LUT gastadas: en la iCE40 el acarreo va dentro de la celda de la LUT; en Gowin cada ALU ocupa
    una LUT, y en la ECP5 cada CCU2 ocupa las dos LUT de una rebanada."""
    return r["lut"] + {"ice40": 0, "gowin": 1, "ecp5": 2}[fam] * r["acarreo"]


def ocupacion(diseno, alias, fam):
    """{eq:ocupacion}: la mayor fracción entre lógica, biestables y DSP."""
    c_lut, c_ff, c_dsp = capacidad(alias)
    r = recursos(diseno, fam)
    fr = [logica(r, fam) / c_lut, r["ff"] / c_ff]
    if r["dsp"]:
        fr.append(r["dsp"] / c_dsp if c_dsp else math.inf)
    return max(fr)


def matriz():
    return [[ocupacion(d, a, f) for a, f in CAPACIDAD] for d in DISENOS]


# ---------------------------------------------------------------- barrido de ocupación de 12a
def barrido(tiempos=False):
    """{fam: [(K, ocupación, [Fmax de cada semilla])]}; «ice40_global» es la variante con SALTO = K/2.
    Con tiempos=True, el tercer elemento son los segundos de colocación y rutado de cada semilla."""
    ev = json.loads((EVID / "12a-ocupacion.json").read_text())
    gl = EVID / "12a-ocupacion-global.json"
    if gl.exists():
        ev["ice40_global"] = json.loads(gl.read_text())["ice40"]
    out = {}
    for fam in ("ice40", "ecp5", "ice40_global"):
        filas = [r for r in ev.get(fam, []) if r.get("ocupacion") and any(r["fmax_mhz"])]
        out[fam] = [(r["k"], r["ocupacion"], r["segundos"] if tiempos else [x for x in r["fmax_mhz"] if x])
                    for r in filas]
    return out


def caida(fam, u_lim):
    """Fmax mediana en el punto de mayor ocupación ≤ u_lim relativa a la mediana del punto de menor ocupación."""
    b = barrido()[fam]
    f0 = float(np.median(b[0][2]))
    sel = [x for x in b if x[1] <= u_lim][-1]
    return sel[1], float(np.median(sel[2])), f0


# ---------------------------------------------------------------- kits
KITS = [("Mínimo", ["tang_nano_20k"]), ("Dos familias", ["tang_nano_20k", "colorlight_i5"]),
        ("Con Kria", ["tang_nano_20k", "colorlight_i5", "kv260"]),
        ("Con radio", ["tang_nano_20k", "colorlight_i5", "kv260", "pluto"])]


def kit(alias):
    precios = [placa(a)["precio"] for a in alias]
    return sum(precios), sum(precios) * (1 + IVA)


def cifras():
    c = {}
    for f in tabla():
        a = f["alias"]
        c[f"{a}_fpga"] = f["fpga"]
        c[f"{a}_celdas"] = coma(f["celdas"]) if f["celdas"] else "a verificar"
        c[f"{a}_dsp"] = coma(f["dsp"]) if f["dsp"] is not None else "a verificar"
        c[f"{a}_bram"] = coma(f["bram"]) if f["bram"] else "a verificar"
        c[f"{a}_falta"] = {(1, 1): "precio y recursos", (1, 0): "precio", (0, 1): "recursos", (0, 0): "nada"}[
            (int(f["falta_precio"]), int(f["falta_recursos"]))]
    t = tabla()
    c["n_tabla"] = str(len(t))
    c["n_precio_verificado"] = str(sum(not f["falta_precio"] for f in t))
    c["n_precio_falta"] = str(sum(f["falta_precio"] for f in t))
    a_, m_, d_ = PLACAS[0]["fecha_consulta"].split("-")
    c["fecha_consulta"] = f"{int(d_)} de {PL.MESES[int(m_) - 1]} de {a_}"
    comp = comparables()
    for f in comp:
        c[f"klut_{f['alias']}"] = f"{coma(coste_klut(f), 2)} USD"
    orden = sorted(comp, key=coste_klut)
    c["klut_min_nombre"], c["klut_min"] = orden[0]["nombre"], c[f"klut_{orden[0]['alias']}"]
    c["klut_max_nombre"], c["klut_max"] = orden[-1]["nombre"], c[f"klut_{orden[-1]['alias']}"]
    c["klut_razon"] = coma(coste_klut(orden[-1]) / coste_klut(orden[0]), 0)
    fr = sorted(pareto(comp), key=lambda f: f["precio"])
    c["pareto_lista"] = ", ".join(f["nombre"] for f in fr)
    c["pareto_n"], c["n_comparables"] = str(len(fr)), str(len(comp))
    # LUT de 4 frente a LUT de 6
    pares = relacion_lut()
    r = np.array([i / k for _, i, k in pares])
    x, y = np.array([k for *_, k in pares], float), np.array([i for _, i, _ in pares], float)
    c["rel_n"] = str(len(pares))
    c["rel_mediana"], c["rel_min"], c["rel_max"] = coma(float(np.median(r)), 1), coma(float(r.min()), 1), coma(float(r.max()), 1)
    c["rel_ajuste"] = coma(float((x @ y) / (x @ x)), 2)
    d = dict((n, (i, k)) for n, i, k in pares)
    for n in ("43b-cordic", "07a-suma-ventana", "06a-barrido", "43a-nco"):
        if n in d:
            t_ = n.split("-")[0]
            c[f"rel_{t_}_ice40"], c[f"rel_{t_}_kria"] = coma(d[n][0]), coma(d[n][1])
            c[f"rel_{t_}"] = coma(d[n][0] / d[n][1], 1)
    # ocupación
    m = matriz()
    for di, dname in enumerate(DISENOS):
        for pj, (a, _) in enumerate(CAPACIDAD):
            c[f"u_{dname.split('-')[0]}_{a}"] = ("sin DSP" if math.isinf(m[di][pj]) else "no cabe" if m[di][pj] > 1
                                                    else f"{coma(100 * m[di][pj], 1)} %")
    rc = recursos("43b-cordic", "ice40")
    c["cordic_lut_ice40"] = coma(rc["lut"])
    c["icebreaker_lut"] = coma(capacidad("icebreaker")[0])
    c["tn9k_dsp_hoja"], c["tn9k_dsp_json"] = coma(HOJA["tang_nano_9k"][2]), coma(placa("tang_nano_9k")["dsp"])
    c["icesugar_lut"] = coma(placa("icesugar_nano")["celdas_logicas_o_LUT"])
    # barrido
    b = barrido()
    bt = barrido(tiempos=True)
    for fam in [f for f in ("ice40", "ecp5", "ice40_global") if b.get(f)]:
        t0, tn = float(np.median(bt[fam][0][2])), float(np.median(bt[fam][-1][2]))
        c[f"b_{fam}_t0"], c[f"b_{fam}_tn"] = f"{coma(t0, 1)} s", f"{coma(tn, 1)} s"
        c[f"b_{fam}_traz"] = coma(tn / t0, 0)
        u0, f0 = b[fam][0][1], float(np.median(b[fam][0][2]))
        c[f"b_{fam}_u0"], c[f"b_{fam}_f0"] = f"{coma(100 * u0, 0)} %", f"{coma(f0, 0)} MHz"
        un, fn = b[fam][-1][1], float(np.median(b[fam][-1][2]))
        c[f"b_{fam}_un"], c[f"b_{fam}_fn"] = f"{coma(100 * un, 0)} %", f"{coma(fn, 0)} MHz"
        c[f"b_{fam}_caida_n"] = f"{coma(100 * (1 - fn / f0), 0)} %"
        u5, f5, _ = caida(fam, 0.55)
        c[f"b_{fam}_u50"], c[f"b_{fam}_f50"] = f"{coma(100 * u5, 0)} %", f"{coma(f5, 0)} MHz"
        c[f"b_{fam}_caida_50"] = f"{coma(100 * (1 - f5 / f0), 0)} %"
        u8, f8, _ = caida(fam, 0.82)
        c[f"b_{fam}_u80"], c[f"b_{fam}_f80"] = f"{coma(100 * u8, 0)} %", f"{coma(f8, 0)} MHz"
        c[f"b_{fam}_caida_80"] = f"{coma(100 * (1 - f8 / f0), 0)} %"
        c[f"b_{fam}_kmax"] = str(b[fam][-1][0])
        c[f"b_{fam}_dt_n"] = f"{coma(1e3 / fn - 1e3 / f0, 1)} ns"       # retardo extra de la {eq:perdida}
        c[f"b_{fam}_dt_50"] = f"{coma(1e3 / f5 - 1e3 / f0, 1)} ns"
        c[f"b_{fam}_t0_ns"] = f"{coma(1e3 / f0, 1)} ns"
        disp = [100 * (max(x[2]) - min(x[2])) / float(np.median(x[2])) for x in b[fam]]
        c[f"b_{fam}_semillas"] = f"{coma(max(disp), 0)} %"
    ev = json.loads((EVID / "12a-ocupacion.json").read_text())
    fallo = [r for r in ev["ice40"] if "error" in r]
    c["b_ice40_k_fallo"] = str(fallo[0]["k"]) if fallo else "—"
    for fam in [f for f in ("ice40", "ecp5") if b.get(f)]:   # ocupación más alta con δ ≤ 10 % (ejercicio 8)
        f0 = float(np.median(b[fam][0][2]))
        ok = [u for _, u, fs in b[fam] if 1 - float(np.median(fs)) / f0 <= 0.10]
        c[f"u10_{fam}"] = f"{coma(100 * max(ok), 0)} %"
    e9 = EVID / "12-e9-carga-dsp.json"
    if e9.exists():
        s9 = json.loads(e9.read_text())["sintesis"]
        for fam in ("ice40", "ecp5", "gowin", "kria"):
            if fam in s9 and "recursos" in s9[fam]:
                c[f"e9_dsp_{fam}"] = coma(s9[fam]["recursos"]["dsp"])
    ev = json.loads((EVID / "12a-ocupacion.json").read_text())
    lc = [r for r in ev["ice40"] if r.get("uso")]
    c["lc_por_unidad_ice40"] = coma((lc[-1]["uso"]["ICESTORM_LC"][0] - lc[0]["uso"]["ICESTORM_LC"][0])
                                    / (lc[-1]["k"] - lc[0]["k"]), 1)
    # 12a: banco y placas
    e12 = json.loads((EVID / "12a-carga.json").read_text())["sintesis"]
    for fam in ("ice40", "ecp5", "gowin", "xilinx", "gatemate"):
        c[f"a_{fam}_lut"], c[f"a_{fam}_ff"] = coma(e12[fam]["recursos"]["lut"]), coma(e12[fam]["recursos"]["ff"])
        c[f"a_{fam}_acarreo"] = coma(e12[fam]["recursos"]["acarreo"])
    for fam in ("ice40", "ecp5"):
        c[f"a_{fam}_fmax"] = f"{coma(e12[fam]['fmax_mhz'], 0)} MHz"
    c["ff_unidad"] = coma((e12["ice40"]["recursos"]["ff"] - 32) // 16)
    c["k26_lut6"] = coma(K26_LUT6)
    c["up5k_ebr"] = str(UP5K_EBR)
    c["nco_ebr_ice40"] = str(recursos("43a-nco", "ice40")["bram"])
    c["a_kria_lut"] = coma(e12["kria"]["recursos"]["lut"])
    c["a_kria_mhz"] = f"{e12['kria']['objetivo_mhz']} MHz"
    pl = json.loads((EVID / "12a-placas.json").read_text())
    c["firma_hex"] = f"0x{pl['firma']:04X}"
    c["firma_bin6"] = format(pl["firma"] & 0x3F, "06b")
    c["firma_bin5"] = format(pl["firma"] & 0x1F, "05b")
    c["firma_ciclos"] = coma(pl["ciclos"])
    for n, mhz in (("tang_nano_20k", 27), ("colorlight_i5", 25), ("icebreaker", 12)):
        c[f"t_firma_{n}"] = f"{coma(pl['ciclos'] / (mhz * 1e3), 2)} ms"
    c["pl_ice40_lc"] = coma(pl["icebreaker"]["uso"]["ICESTORM_LC"][0])
    c["pl_ice40_fmax"] = f"{coma(pl['icebreaker']['fmax_mhz'], 0)} MHz"
    c["pl_ecp5_fmax"] = f"{coma(pl['colorlight_i5']['fmax_mhz'], 0)} MHz"
    c["pl_ecp5_ff"] = coma(pl["colorlight_i5"]["uso"]["TRELLIS_FF"][0])
    # periodo del LFSR de Galois de 12a (máximo: 2^16 − 1)
    v, n = 1, 0
    while True:
        v, n = (v >> 1) ^ (0xB400 if v & 1 else 0), n + 1
        if v == 1:
            break
    c["lfsr_periodo"] = coma(n)
    # actividad (potencia)
    alfa = actividad()
    for n in ("l", "a", "x"):
        c[f"alfa_{n}"] = coma(float(np.mean(alfa[n])), 2)
    c["alfa_media"] = coma(float(np.mean(np.concatenate(list(alfa.values())))), 2)
    c["alfa_a_bajo"], c["alfa_a_alto"] = coma(float(alfa["a"][0]), 2), coma(float(alfa["a"][-1]), 2)
    # kits
    for i, (nombre, alias) in enumerate(KITS):
        s, con = kit(alias)
        c[f"kit{i}_nombre"], c[f"kit{i}_usd"], c[f"kit{i}_iva"] = nombre, usd(s), usd(con)
        c[f"kit{i}_falta"] = "sí" if any(falta(placa(a))[0] for a in alias) else "no"
    c["iva"] = f"{coma(100 * IVA, 0)} %"
    c["usb_ma"] = f"{USB_UNIDAD_MA * USB_UNIDADES} mA"
    c["usb_unidad_ma"] = f"{USB_UNIDAD_MA} mA"
    c["usb_w"] = coma(USB_V * USB_UNIDAD_MA * USB_UNIDADES / 1000, 1) + " W"
    c["usb_v"] = f"{USB_V} V"
    c["pmod_ma"] = f"{PMOD_MA} mA"
    c["kv260_fuente"] = f"{KV260_V} V y {KV260_A} A"
    c["aduana"] = f"{ADUANA_EUR} €"
    c.update(ejercicios())
    return c


def ejercicios():
    """Soluciones numéricas de los ejercicios 4 a 8 (los datos están en el enunciado)."""
    e = {}
    for n, (p, cel) in {"a": (30, 20000), "b": (120, 85000), "c": (12, 1280)}.items():   # ej. 4
        e[f"ej4_{n}"] = f"{coma(p / (cel / 1000), 2)} USD"
        e[f"ej4_{n}_iva"] = f"{coma(p * (1 + IVA) / (cel / 1000), 2)} USD"
    r = (3000, 1200, 6)                                                                    # ej. 5
    for n, cap in {"up5k": (5280, 5280, 8), "gw1nr9": (8640, 6480, 20)}.items():
        fr = [x / y for x, y in zip(r, cap)]
        e[f"ej5_{n}_lut"], e[f"ej5_{n}_ff"], e[f"ej5_{n}_dsp"] = (f"{coma(100 * x, 1)} %" for x in fr)
        e[f"ej5_{n}_u"] = f"{coma(100 * max(fr), 1)} %"
    alfa, cap, v, f, n = 0.5, 10e-15, 1.2, 100e6, 5000                                      # ej. 6
    pw = 0.5 * alfa * cap * v ** 2 * f * n
    e["ej6_p"] = f"{coma(pw * 1e3, 1)} mW"
    e["ej6_n_usb"] = coma(int(USB_V * USB_UNIDAD_MA * USB_UNIDADES / 1000 / (0.5 * alfa * cap * v ** 2 * f)))
    e["ej6_p_cont"] = f"{coma(0.5 * 1.0 * cap * v ** 2 * f * n * 1e3, 1)} mW"
    base = 30 + 45 + 5 + 2 * ADUANA_EUR                                                     # ej. 7 (en euros)
    e["ej7_base"], e["ej7_total"] = f"{coma(base, 0)} €", f"{coma(base * (1 + IVA), 2)} €"
    e["ej7_iva"] = f"{coma(base * IVA, 2)} €"
    e["ej7_sin_aduana"] = f"{coma((30 + 45 + 5) * (1 + IVA), 2)} €"
    return e


_ALFA = None


def actividad():
    global _ALFA
    if _ALFA is None:
        _ALFA = MODELO.actividad(k=16, ciclos=2048)
    return _ALFA


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
