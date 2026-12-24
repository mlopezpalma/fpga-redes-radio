"""Cifras del capítulo 18 (El bucle rápido: IA, simulador y síntesis): {=cap18.clave}.

Todo sale de evidencia/18-ia-experimento.json (ia/experimento18.py: traducciones, mutantes, bancos de la IA y
reparaciones), evidencia/18-control.json (ia/control18.py), evidencia/18-equivalencia.json (ia/equivalencia18.py),
evidencia/18a-formal.json (hdl/18a-integrador/formal/formal.py), la evidencia del banco de 18a y las fórmulas del
capítulo. Las funciones las usan también figuras/18_graficas.py y figuras/18_figuras.py.

Uso: python calculos/cap18.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import json
import math
import random
import re
import sys
from collections import Counter
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import yaml  # noqa: E402

from cap17 import Z95, coma, pct, wilson  # noqa: E402

REPO = Path(__file__).resolve().parents[1]
EV = REPO / "evidencia"
EXP = json.loads((EV / "18-ia-experimento.json").read_text(encoding="utf-8"))
CONTROL = json.loads((EV / "18-control.json").read_text(encoding="utf-8"))
EQUIV = json.loads((EV / "18-equivalencia.json").read_text(encoding="utf-8"))
FORMAL = json.loads((EV / "18a-formal.json").read_text(encoding="utf-8"))
MODELOS = list(EXP["modelos"])
NOMBRE = {"qwen2.5-7b": "Qwen2.5 7B", "llama3.1-8b": "Llama 3.1 8B"}
CORTO = {"qwen2.5-7b": "qwen", "llama3.1-8b": "llama"}
R = EXP["intentos_max"]
TIPOS = ["sintaxis", "no sintetizable", "reset", "latencia", "signo", "anchura", "otro"]

# 18a-integrador: los parámetros del diseño (los mismos de modelo.py)
W18, A18 = 16, 20
LIM18 = 2 ** (A18 - 1) - 1


# ---------------------------------------------------------------- fórmulas del capítulo
def puntuacion(muertos, validos, equivalentes=0):
    """Puntuación de mutación: muertos / (mutantes válidos − equivalentes)."""
    d = validos - equivalentes
    return muertos / d if d else float("nan")


def deteccion(f, T):
    """Probabilidad de que T vectores aleatorios independientes, cada uno con probabilidad f de excitar el fallo y
    propagarlo a una salida, lo detecten."""
    return 1 - (1 - f) ** T


def vectores_necesarios(f, confianza=0.95):
    """T mínimo para detectar con la confianza dada: ln(1 − confianza) / ln(1 − f)."""
    return math.log(1 - confianza) / math.log1p(-f)


def profundidad_minima(W=W18, A=A18):
    """Ciclos para llevar el acumulador de 0 a LIM con el mayor |x| = 2^(W−1): ⌈LIM / 2^(W−1)⌉."""
    return math.ceil((2 ** (A - 1) - 1) / 2 ** (W - 1))


def newcombe(x1, n1, x2, n2, z=Z95):
    """Intervalo de Newcombe (1998, método 10) para p1 − p2, con los intervalos de Wilson de cada proporción."""
    p1, p2 = x1 / n1, x2 / n2
    l1, u1 = wilson(x1, n1, z)
    l2, u2 = wilson(x2, n2, z)
    d = p1 - p2
    return (d - math.sqrt((p1 - l1) ** 2 + (u2 - p2) ** 2), d + math.sqrt((u1 - p1) ** 2 + (p2 - l2) ** 2))


def estimulos_aleatorios_18a():
    """Las dos pruebas aleatorias de hdl/18a-integrador/tb/test_integrador.py, con sus semillas: (rst, val, resta, x)."""
    mn, mx = -(1 << (W18 - 1)), (1 << (W18 - 1)) - 1
    rng = random.Random(18)
    huecos = [(int(k == 150), int(rng.random() < 0.5), rng.randint(0, 1), rng.randint(mn, mx)) for k in range(300)]
    rng = random.Random(1801)
    aleatoria = [(0, int(rng.random() < 0.8), rng.randint(0, 1), rng.randint(mn, mx)) for _ in range(5000)]
    return huecos + aleatoria


def frontera_18a():
    """Para el mutante «s > LIM» → «s >= LIM»: en cada ciclo válido de las pruebas aleatorias, la probabilidad de que
    el x y la resta al azar den s = LIM exactamente, con la y de antes del flanco (eq. frontera). Devuelve la y de
    cada ciclo, la f de cada ciclo, los ciclos válidos y cuántas veces s = ±LIM de verdad."""
    mn, mx = -(1 << (W18 - 1)), (1 << (W18 - 1)) - 1
    y, ys, fs, validos, toques = 0, [], [], 0, 0
    for rst, val, resta, x in estimulos_aleatorios_18a():
        f = 0.0
        if rst:
            y = 0
        elif val:
            validos += 1
            # suma: x = LIM − y; resta: x = y − LIM; cada una con probabilidad 1/2 y x uniforme en 2^W valores
            f = 0.5 * (mn <= LIM18 - y <= mx) * 2.0 ** -W18 + 0.5 * (mn <= y - LIM18 <= mx) * 2.0 ** -W18
            s = y - x if resta else y + x
            toques += abs(s) == LIM18
            y = min(max(s, -LIM18), LIM18)
        ys.append(y)
        fs.append(f)
    return ys, fs, validos, toques


# ---------------------------------------------------------------- traducciones
def traducciones(modelo=None, destino=None):
    return [t for t in EXP["traducciones"] if (modelo is None or t["modelo"] == modelo)
            and (destino is None or t["destino"] == destino)]


def compila_alguno(ts):
    return sum(any(t["compila"]) for t in ts)


def tipos_intentos(ts, cual=None):
    """Tipos de fallo de todos los intentos (cual=None), del primero (0) o del último (-1)."""
    c = Counter()
    for t in ts:
        tt = t["tipos"] if cual is None else [t["tipos"][cual]]
        c.update(x for x in tt if x)
    return c


# ---------------------------------------------------------------- mutantes
def estado_mutante(m):
    if m.get("memoria_agotada"):
        return "memoria"
    if not m.get("compila"):
        return "no compila"
    if m.get("agotado"):
        return "muerto"            # el banco no termina: también lo delata
    return "vive" if m["pasa"] else "muerto"


def equivalencia(diseno, n):
    return EQUIV.get(f"{diseno}/m{n:02d}", {}).get("resultado")


def resumen_mutantes():
    """Por diseño: total, no compilan, memoria agotada, muertos, vivos y, de los vivos, cuántos son equivalentes
    demostrados (PASS), iguales sin demostrar (UNKNOWN) y distintos (FAIL: un hueco del banco)."""
    out = {}
    for d in EXP["mutantes"]:
        c = Counter(estado_mutante(m) for m in d["mutantes"])
        vivos = [m for m in d["mutantes"] if estado_mutante(m) == "vive"]
        e = Counter(equivalencia(d["diseno"], m["n"]) for m in vivos)
        validos = c["muerto"] + c["vive"]
        out[d["diseno"]] = {"total": len(d["mutantes"]), "no_compila": c["no compila"], "memoria": c["memoria"],
                            "muertos": c["muerto"], "vivos": c["vive"], "validos": validos,
                            "equivalentes": e["PASS"], "iguales": e["UNKNOWN"], "huecos": e["FAIL"],
                            "sin_decidir": len(vivos) - e["PASS"] - e["UNKNOWN"] - e["FAIL"]}
    return out


def huecos():
    """Los mutantes vivos que el formal demuestra distintos, con el ciclo del contraejemplo."""
    out = []
    for d in EXP["mutantes"]:
        for m in d["mutantes"]:
            r = EQUIV.get(f"{d['diseno']}/m{m['n']:02d}")
            if estado_mutante(m) == "vive" and r and r["resultado"] == "FAIL":
                out.append({"diseno": d["diseno"], "n": m["n"], "linea": m["linea"], "antes": m["antes"],
                            "despues": m["despues"], "ciclo": r.get("ciclo")})
    return out


# ---------------------------------------------------------------- bancos escritos por la IA
CAUSAS_BANCO = [   # (causa, patrón en el registro del banco), en este orden
    ("API de cocotb 1.x", r"cocotb\.(bus|binary|lib)\b|TestFailure|attribute 'integer'|cannot import name 'trigger'"),
    ("Python que no compila", r"SyntaxError|IndentationError"),
    ("puertos que no existen", r"contains no child object named"),
    ("la señal en vez de su valor", r"LogicObject' and"),
]


def causa_banco(b):
    if b["con_bueno"].get("agotado"):
        return "no termina"
    if b["con_bueno"].get("pasa"):
        return "pasa"
    texto = (REPO / "ia" / "generado18" / "banco-ia" / b["modelo"] / b["diseno"] / f"semilla-{b['semilla']}"
             / "resultado.json").read_text(encoding="utf-8")
    for causa, patron in CAUSAS_BANCO:
        if re.search(patron, texto):
            return causa
    return "nombres y módulos"


# ---------------------------------------------------------------- reparaciones
def reparaciones(condicion=None, modelo=None):
    return [r for r in EXP["reparaciones"] if (condicion is None or r["condicion"] == condicion)
            and (modelo is None or r["modelo"] == modelo)]


def compila_reparacion(rs):
    """Intentos de reparación (k ≥ 1) que compilan, y total."""
    its = [i for r in rs for i in r["intentos"] if i["intento"] > 0]
    return sum(i["compila"] for i in its), len(its)


def compila_ultimo(rs):
    return sum(r["intentos"][-1]["compila"] for r in rs)


def fraccion_pruebas(rs, k):
    v = [i["pruebas"][0] / i["pruebas"][1] for r in rs for i in r["intentos"]
         if i["intento"] == k and i.get("pruebas") and i["pruebas"][1]]
    return (sum(v) / len(v), len(v)) if v else (float("nan"), 0)


def mejora(rs):
    """Reparaciones cuyo mejor intento pasa más pruebas que el punto de partida (k = 0)."""
    n = 0
    for r in rs:
        p0 = r["intentos"][0].get("pruebas", [0, 1])
        mejor = max((i["pruebas"][0] for i in r["intentos"][1:] if i.get("pruebas")), default=0)
        n += mejor > p0[0]
    return n


# ---------------------------------------------------------------- claves
def claves():
    k = {}
    ts = EXP["traducciones"]
    k["t_disenos"] = str(len({t["diseno"] for t in ts}))
    lineas = []
    for d in sorted({t["diseno"] for t in ts}):
        cfg = yaml.safe_load((REPO / "hdl" / d / "fpga.yaml").read_text(encoding="utf-8"))
        f = [x for x in cfg["verilog"] if x.startswith("rtl/")][0]
        lineas.append(len((REPO / "hdl" / d / f).read_text(encoding="utf-8").splitlines()))
    k["t_lineas_min"], k["t_lineas_max"] = str(min(lineas)), str(max(lineas))
    k["intentos"] = str(R)
    k["t_n"] = str(len(ts))
    k["t_semillas"] = str(len({t["semilla"] for t in ts}))
    k["t_intentos"] = str(sum(len(t["compila"]) for t in ts))
    k["t_pasan"] = str(sum(bool(t["intento_pasa"]) for t in ts))
    lo, hi = wilson(0, len(ts))
    k["t_sup"] = pct(hi, 1)
    k["t_compila"] = str(compila_alguno(ts))
    k["t_compila_pct"] = pct(compila_alguno(ts) / len(ts))
    for m in MODELOS:
        for dest in ("verilog", "vhdl"):
            tt = traducciones(m, dest)
            k[f"t_{CORTO[m]}_{dest}_n"] = str(len(tt))
            k[f"t_{CORTO[m]}_{dest}_compila"] = str(compila_alguno(tt))
    for dest in ("verilog", "vhdl"):
        tt = traducciones(destino=dest)
        k[f"t_{dest}_compila"] = str(compila_alguno(tt))
        k[f"t_{dest}_compila_pct"] = pct(compila_alguno(tt) / len(tt))
    ti = tipos_intentos(ts)
    tot = sum(ti.values())
    k["t_intentos_fallo"] = str(tot)
    for t in TIPOS:
        k[f"t_tipo_{t.replace(' ', '_')}"] = str(ti[t])
    k["t_sintaxis_pct"] = pct(ti["sintaxis"] / tot)
    k["t_tgen"] = coma(sum(sum(t["seg_gen"]) for t in ts) / int(k["t_intentos"]), 1) + " s"
    k["t_horas"] = coma(sum(sum(t["seg_gen"]) + sum(t["seg_banco"]) for t in ts) / 3600, 1) + " h"
    k["control_pasa"] = str(sum(c["pasa"] for c in CONTROL))
    k["control_n"] = str(len(CONTROL))

    # mutantes
    rm = resumen_mutantes()
    tot = Counter()
    for d, v in rm.items():
        tot.update(v)
        c = d.split("-")[0]
        for x in ("total", "no_compila", "memoria", "muertos", "vivos", "equivalentes", "iguales", "huecos"):
            k[f"m_{c}_{x}"] = str(v[x])
        k[f"m_{c}_bruta"] = pct(puntuacion(v["muertos"], v["validos"]))
        k[f"m_{c}_neta"] = pct(puntuacion(v["muertos"], v["validos"], v["equivalentes"] + v["iguales"]))
    for x in ("total", "no_compila", "memoria", "muertos", "vivos", "validos", "equivalentes", "iguales", "huecos",
              "sin_decidir"):
        k[f"m_{x}"] = str(tot[x])
    k["m_disenos"] = str(len(rm))
    agot = [v["ciclos_iguales"] for v in EQUIV.values() if v["resultado"] == "tiempo agotado"]
    k["m_ciclos_min"], k["m_ciclos_max"] = (str(min(agot)), str(max(agot))) if agot else ("—", "—")
    vivos_34c = [m for d in EXP["mutantes"] if d["diseno"] == "34c-crc" for m in d["mutantes"]
                 if estado_mutante(m) == "vive"]
    k["m_34c_rama"] = str(sum(m["linea"] in (42, 43) for m in vivos_34c))     # rama de REFLEJADO = 0
    k["m_34c_cabeceras"] = str(sum(m["linea"] in (21, 32) for m in vivos_34c))   # cabeceras de las funciones
    for h in huecos():
        k[f"h_{h['diseno'].split('-')[0]}_ciclo"] = str(h["ciclo"])
    k["m_max"] = "30"
    k["m_bruta"] = pct(puntuacion(tot["muertos"], tot["validos"]))
    k["m_neta"] = pct(puntuacion(tot["muertos"], tot["validos"], tot["equivalentes"] + tot["iguales"]))
    k["m_profundidad"] = "40"
    seg = [v.get("segundos") for v in EQUIV.values() if v.get("segundos") is not None]
    k["m_formal_seg_max"] = coma(max(seg), 0) + " s" if seg else "—"
    k["m_formal_seg_med"] = coma(sorted(seg)[len(seg) // 2], 0) + " s" if seg else "—"

    # el mutante de frontera de 18a y la probabilidad de detectarlo con las pruebas aleatorias del banco
    ys, fs, validos, toques = frontera_18a()
    cerca = sum(f > 0 for f in fs)
    lam = sum(fs)
    k["f_bit"] = "2⁻¹⁶"
    k["f_validos"] = coma(validos, 0)
    k["f_cerca"] = coma(cerca, 0)
    k["f_cerca_pct"] = pct(cerca / validos, 1)
    k["f_lambda"] = coma(lam, 4)
    k["f_pdet"] = pct(1 - math.prod(1 - f for f in fs), 2)
    k["f_cota"] = pct(deteccion(2.0 ** -W18, validos), 1)
    k["f_toques"] = str(toques)
    k["f_T95"] = coma(int(round(vectores_necesarios(2.0 ** -W18), -3)), 0)
    k["d_min"] = str(profundidad_minima())
    hs = [h for h in huecos() if h["diseno"] == "18a-integrador"]
    k["h18_ciclos"] = " y ".join(str(c) for c in sorted({h["ciclo"] for h in hs}))

    # bancos de la IA
    bs = EXP["bancos_ia"]
    k["b_n"] = str(len(bs))
    k["b_disenos"] = str(len({b["diseno"] for b in bs}))
    k["b_por_modelo"] = str(len(bs) // len(MODELOS))
    k["b_pasan_bueno"] = str(sum(b["con_bueno"].get("pasa", False) for b in bs))
    k["b_sup"] = pct(wilson(0, len(bs))[1], 0)
    cb = Counter(causa_banco(b) for b in bs)
    for causa in [c for c, _ in CAUSAS_BANCO] + ["no termina", "nombres y módulos"]:
        k["b_" + re.sub(r"\W+", "_", causa).strip("_")] = str(cb[causa])
    for m in MODELOS:
        cm = Counter(causa_banco(b) for b in bs if b["modelo"] == m)
        k[f"b_{CORTO[m]}_api"] = str(cm["API de cocotb 1.x"])
        k[f"b_{CORTO[m]}_sintaxis"] = str(cm["Python que no compila"])
    k["b_corren"] = str(sum(any(sum(v) for v in b["con_bueno"].get("pruebas", {}).values()) for b in bs))

    # reparaciones
    rs = EXP["reparaciones"]
    k["r_partidas"] = str(len({(r["id"], r["modelo"], r["semilla"]) for r in rs}))
    k["r_n"] = str(len(rs))
    k["r_pasan"] = str(sum(any(i["pasa"] for i in r["intentos"]) for r in rs))
    k["r_sup"] = pct(wilson(0, len(rs))[1], 1)
    for c in ("rico", "simple"):
        x, n = compila_reparacion(reparaciones(c))
        k[f"r_{c}_comp"] = pct(x / n)
        k[f"r_{c}_comp_x"], k[f"r_{c}_comp_n"] = str(x), str(n)
        k[f"r_{c}_mejora"] = str(mejora(reparaciones(c)))
        for kk in range(R):
            fp, nn = fraccion_pruebas(reparaciones(c), kk)
            k[f"r_{c}_pruebas_k{kk}"] = pct(fp, 1)
    x1, n1 = compila_reparacion(reparaciones("rico"))
    x2, n2 = compila_reparacion(reparaciones("simple"))
    lo, hi = newcombe(x1, n1, x2, n2)
    k["r_dif"] = coma(100 * (x1 / n1 - x2 / n2), 0) + " puntos"
    k["r_dif_ic"] = f"de {coma(100 * lo, 0)} a {coma(100 * hi, 0)} puntos"
    k["r_n_por_cond"] = str(len(reparaciones("rico")))

    # formal de 18a
    k["fo_prove_seg"] = coma(FORMAL["prove"]["segundos"], 1) + " s"
    k["fo_prove_k"] = str(FORMAL["prove"]["ultimo_paso"] + 1)
    k["fo_fallo_paso"] = str(FORMAL["fallo_bmc"]["ultimo_paso"])
    k["fo_fallo_seg"] = coma(FORMAL["fallo_bmc"]["segundos"], 1) + " s"
    ce = FORMAL["fallo_bmc"]["contraejemplo"]
    k["fo_fallo_x"] = coma(ce[1]["x"], 0)
    b = FORMAL["barrido"]
    k["fo_barrido_min"] = f"{coma(b[0]['segundos'], 1)} s a {b[0]['profundidad']} ciclos"
    k["fo_barrido_max"] = f"{coma(b[-1]['segundos'], 1)} s a {b[-1]['profundidad']} ciclos"

    # banco y síntesis de 18a
    ev = json.loads((EV / "18a-integrador.json").read_text(encoding="utf-8"))
    k["a_pruebas"] = str(sum(v["pasan"] for v in ev["simulacion"].values()))
    s = ev["sintesis"]
    k["a_ff_ecp5"] = str(s["ecp5"]["recursos"]["ff"])
    k["a_lut_ecp5"] = str(s["ecp5"]["recursos"]["lut"])
    k["a_acarreo_ecp5"] = str(s["ecp5"]["recursos"]["acarreo"])
    k["a_fmax_ecp5"] = coma(s["ecp5"]["fmax_mhz"], 0) + " MHz"
    k["a_lut_ice40"] = str(s["ice40"]["recursos"]["lut"])
    k["a_fmax_ice40"] = coma(s["ice40"]["fmax_mhz"], 0) + " MHz"
    k["a_kria_obj"] = f"{s['kria']['objetivo_mhz']} MHz"
    k["a_kria_wns"] = coma(s["kria"]["wns_ns"], 3) + " ns"
    k["a_kria_lut"] = str(s["kria"]["recursos"]["lut"])
    k["a_seg_sim"] = coma(max(v["segundos"] for v in ev["simulacion"].values()), 1) + " s"
    k["a_seg_ecp5"] = coma(s["ecp5"]["segundos"], 1) + " s"
    k["a_seg_kria"] = coma(s["kria"]["segundos"], 0) + " s"
    k["lim"] = coma(LIM18, 0)
    # soluciones (soluciones/18.md)
    k["s1_bruta"], k["s1_neta"] = pct(puntuacion(40, 60), 1), pct(puntuacion(40, 60, 12), 1)
    k["s1_max"] = pct(1 - 0.30)
    k["s2_cerca"] = pct((2 ** (W18 - 1) + 1) / (2 * LIM18 + 1), 2)
    k["s3_d"] = str(profundidad_minima())
    k["s3_d1000"] = str(math.ceil(LIM18 / 1000))
    k["s5_f"] = "2⁻¹²"
    k["s5_T95"] = coma(math.ceil(vectores_necesarios(2.0 ** -12, 0.95)), 0)
    k["s5_T99"] = coma(math.ceil(vectores_necesarios(2.0 ** -12, 0.99)), 0)
    sol = {}
    for d in ("18-e6-frontera", "18-e7-integrador-asim", "18-e8-integrador-xs"):
        sol[d] = json.loads((EV / f"{d}.json").read_text(encoding="utf-8"))
    for d, c in (("18-e7-integrador-asim", "s7"), ("18-e8-integrador-xs", "s8"), ("18-e6-frontera", "s6")):
        sx = sol[d]["sintesis"]
        k[f"{c}_pruebas"] = str(sum(v["pasan"] for v in sol[d]["simulacion"].values()))
        for fam in ("ecp5", "ice40"):
            k[f"{c}_lut_{fam}"] = str(sx[fam]["recursos"]["lut"])
            k[f"{c}_ff_{fam}"] = str(sx[fam]["recursos"]["ff"])
            k[f"{c}_acarreo_{fam}"] = str(sx[fam]["recursos"]["acarreo"])
            k[f"{c}_fmax_{fam}"] = coma(sx[fam]["fmax_mhz"], 0) + " MHz"
    e6 = json.loads((EV / "18-e6-mutantes.json").read_text(encoding="utf-8"))
    k["s6_vivos_antes"] = str(len(e6))
    k["s6_vivos_despues"] = str(sum(v["vive"] for v in e6.values()))
    k["s6_muertos"] = ", ".join(f"{v['antes']} → {v['despues']} (línea {v['linea']})" for v in e6.values()
                                if not v["vive"])
    k["s7_formal"] = json.loads((EV / "18-e7-formal.json").read_text(encoding="utf-8"))["prove"]["resultado"]
    k["a_bits"], k["w_bits"] = str(A18), str(W18)
    k["a_pruebas_n"] = str(max(v["pasan"] for v in ev["simulacion"].values()))
    # en la placa: x = 30 000 cada 100 ms, y la frontera con 16 sumas de 2^(W-1) − 1
    x_placa = 30000
    k["placa_x"] = coma(x_placa, 0)
    k["placa_pasos"] = str(math.ceil(LIM18 / x_placa))
    k["placa_s"] = coma(math.ceil(LIM18 / x_placa) * 0.1, 1) + " s"
    xm = 2 ** (W18 - 1) - 1
    k["placa_xm"] = coma(xm, 0)
    k["placa_y16"] = coma(16 * xm, 0)
    k["placa_resto"] = str(LIM18 - 16 * xm)
    return k


if __name__ == "__main__":
    print(json.dumps(claves(), ensure_ascii=False, indent=1))
