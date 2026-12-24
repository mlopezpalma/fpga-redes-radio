"""Cifras del capítulo 17 (Generar HDL con IA): {=cap17.clave}.

Todo sale de ia/resultados.json (lo escribe ia/experimento.py), de evidencia/17-clasificador.json
(ia/valida_clasificador.py), de la evidencia del banco de hdl/17a-media-exp y de las fórmulas del capítulo.
Las funciones las usan también figuras/17_graficas.py y figuras/17_figuras.py.

Uso: python calculos/cap17.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import json
import math
import sys
from collections import Counter
from pathlib import Path

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
RES = json.loads((REPO / "ia" / "resultados.json").read_text(encoding="utf-8"))
EJEC = RES["ejecuciones"]
MODELOS = list(RES["modelos"])                    # claves cortas: qwen2.5-7b, llama3.1-8b
NOMBRE = {"qwen2.5-7b": "Qwen2.5 7B", "llama3.1-8b": "Llama 3.1 8B"}
R = RES["intentos_max"]
TIPOS = ["sintaxis", "no sintetizable", "reset", "latencia", "signo", "anchura", "otro"]
Z95 = 1.959964


# ---------------------------------------------------------------- formato
def coma(v, dec=1):
    if isinstance(v, int):
        return ("−" if v < 0 else "") + (f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v)))
    s = f"{abs(v):.{dec}f}".replace(".", ",")
    return ("−" if v < 0 else "") + s


def pct(v, dec=0):
    return coma(100 * v, dec) + " %"


# ---------------------------------------------------------------- estadística del capítulo
def pass_k(n, c, k):
    """Estimador sin sesgo de Chen y otros (2021): 1 - C(n-c, k)/C(n, k)."""
    if n - c < k:
        return 1.0
    return 1.0 - math.comb(n - c, k) / math.comb(n, k)


def wilson(x, n, z=Z95):
    """Intervalo de Wilson (1927) para una proporción x/n."""
    if n == 0:
        return (0.0, 1.0)
    p = x / n
    c = (p + z * z / (2 * n)) / (1 + z * z / n)
    m = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / (1 + z * z / n)
    return (max(0.0, c - m), min(1.0, c + m))


def wald(x, n, z=Z95):
    if n == 0:
        return (0.0, 1.0)
    p = x / n
    m = z * math.sqrt(p * (1 - p) / n)
    return (p - m, p + m)


def independiente(p, r):
    """Probabilidad de pasar en r intentos independientes de probabilidad p."""
    return 1 - (1 - p) ** r


def reparacion(p, q, r):
    """Pasa a la primera con p; cada reparación posterior acierta con q."""
    return 1 - (1 - p) * (1 - q) ** (r - 1)


def intentos_esperados(p, q, R):
    """Número medio de intentos con un tope de R: 1 + (1-p)(1 + (1-q) + … + (1-q)^(R-2))."""
    return 1 + (1 - p) * sum((1 - q) ** j for j in range(R - 1))


# ---------------------------------------------------------------- datos por modelo
def de(modelo):
    return [e for e in EJEC if e["modelo"] == modelo]


def ids_comunes():
    """Prompts que tienen las mismas semillas hechas con los dos modelos (para comparar en igualdad)."""
    por = {}
    for e in EJEC:
        por.setdefault((e["id"], e["semilla"]), set()).add(e["modelo"])
    return {k for k, v in por.items() if len(v) == len(MODELOS)}


def acumulada(ej, r):
    return sum(1 for e in ej if e["intento_pasa"] and e["intento_pasa"] <= r)


def por_prompt(ej):
    d = {}
    for e in ej:
        d.setdefault(e["id"], []).append(e)
    return d


def pass_k_modelo(ej, k):
    """pass@k medio de los prompts, con el estimador sin sesgo; n = semillas hechas de cada prompt."""
    v = [pass_k(len(es), sum(e["intento_pasa"] == 1 for e in es), k) for es in por_prompt(ej).values()
         if len(es) >= k]
    return sum(v) / len(v) if v else float("nan")


def pass_k_bucle(ej, k):
    v = [pass_k(len(es), sum(bool(e["intento_pasa"]) for e in es), k) for es in por_prompt(ej).values()
         if len(es) >= k]
    return sum(v) / len(v) if v else float("nan")


def q_reparacion(ej):
    """Probabilidad medida de que un intento de reparación pase, dado que el anterior falló."""
    ok = tot = 0
    for e in ej:
        for k in range(2, e["n_intentos"] + 1):
            tot += 1
            ok += e["intento_pasa"] == k
    return ok / tot if tot else 0.0, ok, tot


def compila_r(ej, r):
    """Fracción de ejecuciones cuyo intento r compila (las que pasaron antes cuentan como compiladas)."""
    n = 0
    for e in ej:
        c = e.get("compila", [])
        n += (c[r - 1] if r <= len(c) else bool(e["intento_pasa"]))
    return n / len(ej) if ej else 0.0


def compila_hasta(ej, r):
    """Fracción de ejecuciones que han compilado en alguno de los r primeros intentos."""
    return sum(any(e.get("compila", [])[:r]) for e in ej) / len(ej) if ej else 0.0


def q_compila(ej):
    """P(el intento siguiente compila | el anterior no compiló) y P(deja de compilar | compilaba)."""
    ok = tot = pierde = tot2 = 0
    for e in ej:
        c = e.get("compila", [])
        for a, b in zip(c, c[1:]):
            if not a:
                tot += 1
                ok += b
            else:
                tot2 += 1
                pierde += not b
    return ok / tot if tot else 0.0, ok, tot, pierde / tot2 if tot2 else 0.0, pierde, tot2


PATRONES = {   # costumbres del código generado, contadas en los primeros intentos en Verilog
    "reset_asinc": r"@\s*\([^)]*(posedge|negedge)\s+(rst|reset|rst_n)\b",
    "systemverilog": r"\blogic\b|\balways_ff\b|\balways_comb\b",
    "rst_n": r"\brst_n\b",
    "initial": r"^\s*initial\b",
    "incluye_banco": r"`include\s+\"[^\"]*\.py\"",
}


def costumbres(modelo, intento=1):
    """{patrón: (veces, total)} sobre el código generado (rtl/generado.v o .sv) del intento dado."""
    import re as _re
    sys.dont_write_bytecode = True
    prom = {p["id"]: p["prompt"] for p in prompts()}
    tot, c = 0, {k: 0 for k in PATRONES}
    c["sin_signed"], con_signo = 0, 0
    for f in sorted((REPO / "ia" / "generado" / modelo).glob(f"*/semilla-*/intento-{intento}/rtl/generado.*")):
        if f.suffix not in (".v", ".sv"):
            continue
        t = f.read_text(encoding="utf-8", errors="replace")
        tot += 1
        for k, pat in PATRONES.items():
            c[k] += bool(_re.search(pat, t, _re.M))
        pid = f.parents[3].name
        if "con signo" in prom.get(pid, ""):
            con_signo += 1
            c["sin_signed"] += not _re.search(r"\bsigned\b", t)
    return c, tot, con_signo


def lineas_humano():
    """Líneas de las fuentes del diseño humano que sustituye la IA (complejidad del encargo)."""
    import yaml
    sys.path.insert(0, str(REPO / "ia"))
    out = {}
    for e in {x["id"]: x for x in EJEC}.values():
        pr = next((p for p in prompts() if p["id"] == e["id"]), None)
        if not pr:
            continue
        d = REPO / pr["banco"]
        cfg = yaml.safe_load((d / "fpga.yaml").read_text(encoding="utf-8"))
        fuentes = [f for f in cfg["verilog"] if f.startswith("rtl/") and not f.startswith("rtl/hls/")]
        out[e["id"]] = sum(len((d / f).read_text(encoding="utf-8").splitlines()) for f in fuentes[:1]) or None
    return out


def prompts():
    lista = []
    for f in sorted((REPO / "ia" / "prompts").glob("*.json")):
        lista += json.loads(f.read_text(encoding="utf-8"))
    return lista


def tipos(ej, campo):
    c = Counter(e[campo] for e in ej if e[campo])
    return {t: c.get(t, 0) for t in TIPOS}


# ---------------------------------------------------------------- claves
def claves():
    C_pk = pass_k
    k = {}
    ids = sorted({e["id"] for e in EJEC})
    k["n_prompts"] = str(len(ids))
    k["n_ejecuciones"] = str(len(EJEC))
    k["n_intentos"] = coma(sum(e["n_intentos"] for e in EJEC))
    k["n_semillas"] = str(len({e["semilla"] for e in EJEC}))
    completas = [sd for sd in sorted({e["semilla"] for e in EJEC})
                 if all(sum(1 for e in EJEC if e["semilla"] == sd and e["modelo"] == m) >= len(ids) for m in MODELOS)]
    k["semillas_completas"] = ", ".join(map(str, completas)) or "ninguna"
    k["temperatura"] = coma(RES["opciones"]["temperature"], 1)
    k["top_p"] = coma(RES["opciones"]["top_p"], 2)
    k["contexto"] = coma(RES["opciones"]["num_ctx"])
    k["intentos_max"] = str(R)
    k["reparaciones"] = str(R - 1)
    k["fecha"] = RES["fecha"].split()[0]
    k["n_prompts_libro"] = str(len(RES["prompts"]))
    k["n_lenguaje_verilog"] = str(sum(1 for p in prompts() if p["id"] in ids and
                                      not any(w in p["prompt"][:90] for w in ("VHDL", "Amaranth", "HLS", "C++"))))
    for m in MODELOS:
        ej = de(m)
        s = m.split("-")[0].replace(".", "")          # qwen25, llama31
        n = len(ej)
        p1 = sum(e["intento_pasa"] == 1 for e in ej)
        pf = acumulada(ej, R)
        k[f"{s}_n"] = str(n)
        k[f"{s}_prompts"] = str(len({e['id'] for e in ej}))
        k[f"{s}_pasa1"] = str(p1)
        k[f"{s}_pasaf"] = str(pf)
        k[f"{s}_p1"] = pct(p1 / n if n else 0, 1)
        k[f"{s}_pf"] = pct(pf / n if n else 0, 1)
        lo, hi = wilson(p1, n)
        k[f"{s}_p1_ic"] = f"{pct(lo, 1)} – {pct(hi, 1)}"
        lo, hi = wilson(pf, n)
        k[f"{s}_pf_ic"] = f"{pct(lo, 1)} – {pct(hi, 1)}"
        wl, wh = wald(p1, n)
        k[f"{s}_p1_wald"] = f"{pct(wl, 1)} – {pct(wh, 1)}"
        k[f"{s}_compila1"] = pct(sum(e["compila_1"] for e in ej) / n if n else 0)
        for kk in (1, 2, 3):
            v = pass_k_modelo(ej, kk)
            k[f"{s}_passk{kk}"] = pct(v, 1) if v == v else "—"
            v = pass_k_bucle(ej, kk)
            k[f"{s}_passkb{kk}"] = pct(v, 1) if v == v else "—"
        for rr in range(1, R + 1):
            k[f"{s}_compila_r{rr}"] = pct(compila_r(ej, rr))
        k[f"{s}_compila_alguno"] = pct(compila_hasta(ej, R))
        k[f"{s}_compila_alguno_n"] = str(round(compila_hasta(ej, R) * n))
        qc, okc, totc, pc, pok, ptot = q_compila(ej)
        k[f"{s}_qc"], k[f"{s}_qc_ok"], k[f"{s}_qc_tot"] = pct(qc, 1), str(okc), str(totc)
        k[f"{s}_pierde"], k[f"{s}_pierde_ok"], k[f"{s}_pierde_tot"] = pct(pc), str(pok), str(ptot)
        pc1 = compila_r(ej, 1)
        k[f"{s}_compila_indep"] = pct(independiente(pc1, R))
        k[f"{s}_compila_repar"] = pct(reparacion(pc1, qc, R))
        k[f"{s}_alguna_prueba"] = str(sum(any(p[0] > 0 for p in e.get("pruebas", [])) for e in ej))
        k[f"{s}_p_sup"] = pct(wilson(pf, n)[1], 1)
        cc, ctot, csig = costumbres(m)
        for kk, v in cc.items():
            base = csig if kk == "sin_signed" else ctot
            k[f"{s}_c_{kk}"] = pct(v / base if base else 0)
            k[f"{s}_c_{kk}_n"] = str(v)
        k[f"{s}_c_tot"], k[f"{s}_c_consigno"] = str(ctot), str(csig)
        q, ok, tot = q_reparacion(ej)
        k[f"{s}_q"] = pct(q, 1)
        k[f"{s}_q_ok"], k[f"{s}_q_tot"] = str(ok), str(tot)
        p = p1 / n if n else 0
        k[f"{s}_indep"] = pct(independiente(p, R), 1)
        k[f"{s}_repar"] = pct(reparacion(p, q, R), 1)
        gen = [t for e in ej for t in e["seg_gen"]]
        ban = [t for e in ej for t in e["seg_banco"]]
        if not gen:
            continue
        tg, tb = sum(gen) / len(gen), sum(ban) / len(ban)
        k[f"{s}_tgen"] = coma(tg, 1) + " s"
        k[f"{s}_tbanco"] = coma(tb, 1) + " s"
        k[f"{s}_tokens"] = coma(round(sum(t for e in ej for t in e["tokens"]) / len(gen)))
        k[f"{s}_lineas"] = coma(round(sum(t for e in ej for t in e["lineas"]) / len(gen)))
        en = intentos_esperados(p, q, R)
        k[f"{s}_en"] = coma(en, 2)
        k[f"{s}_t_ejec"] = coma(en * (tg + tb), 0) + " s"
        pr = pf / n if n else 0
        k[f"{s}_t_por_bueno"] = (coma(en * (tg + tb) / pr / 60, 1) + " min") if pr else "—"
        k[f"{s}_horas"] = coma(sum(gen + ban) / 3600, 1) + " h"
        t1 = tipos(ej, "tipo_1")
        tf = tipos(ej, "tipo_final")
        for t in TIPOS:
            cl = t.replace(" ", "_")
            k[f"{s}_t1_{cl}"] = str(t1[t])
            k[f"{s}_tf_{cl}"] = str(tf[t])
        fallos1 = sum(t1.values())
        k[f"{s}_fallos1"] = str(fallos1)
        k[f"{s}_sintaxis1_pct"] = pct(t1["sintaxis"] / fallos1 if fallos1 else 0)
        # síntesis de los que pasan frente al humano (ECP5)
        rat_l, rat_f = [], []
        for e in ej:
            if e["ecp5"] and e["ecp5"].get("recursos"):
                h = RES["humano_ecp5"].get(e["id"], {}).get("recursos")
                if h and h["lut"] + h["acarreo"] and h["ff"]:
                    g = e["ecp5"]["recursos"]
                    rat_l.append((g["lut"] + g["acarreo"]) / (h["lut"] + h["acarreo"]))
                    rat_f.append(g["ff"] / h["ff"])
        k[f"{s}_n_sint"] = str(len(rat_l))
        if rat_l:
            rat_l.sort()
            rat_f.sort()
            k[f"{s}_lut_mediana"] = coma(rat_l[len(rat_l) // 2], 2)
            k[f"{s}_ff_mediana"] = coma(rat_f[len(rat_f) // 2], 2)
            k[f"{s}_lut_rango"] = f"{coma(rat_l[0], 2)} a {coma(rat_l[-1], 2)}"
        else:
            k[f"{s}_lut_mediana"] = k[f"{s}_ff_mediana"] = k[f"{s}_lut_rango"] = "—"
        k[f"{s}_ids_pasan"] = ", ".join(sorted({e["id"] for e in ej if e["intento_pasa"]})) or "ninguno"
        lsb = [e for e in ej if e["tipo_final"] == "otro"]
        k[f"{s}_otro_final"] = str(len(lsb))
    # todos los modelos juntos
    n = len(EJEC)
    p1 = sum(e["intento_pasa"] == 1 for e in EJEC)
    pf = acumulada(EJEC, R)
    k["total_p1"], k["total_pf"] = pct(p1 / n, 1), pct(pf / n, 1)
    k["total_pasa1"], k["total_pasaf"] = str(p1), str(pf)
    lo, hi = wilson(pf, n)
    k["total_pf_ic"] = f"{pct(lo, 1)} – {pct(hi, 1)}"
    comp = Counter(t for e in EJEC for t in e["tipos"] if t and t != "sintaxis")
    k["comp_intentos"] = str(sum(comp.values()))
    for t in TIPOS[1:]:
        k[f"comp_{t.replace(' ', '_')}"] = str(comp.get(t, 0))
    k["total_sup"] = pct(wilson(pf, n)[1], 1)
    k["total_regla3"] = pct(3 / n, 1)
    k["prompts_alguno"] = str(len({e["id"] for e in EJEC if e["intento_pasa"]}))
    k["prompts_ninguno"] = str(len(ids) - len({e["id"] for e in EJEC if e["intento_pasa"]}))
    # tamaño: los que pasan frente a los que no
    lh = lineas_humano()
    pasan = {e["id"] for e in EJEC if e["intento_pasa"]}
    a = sorted(lh[i] for i in pasan if lh.get(i))
    b = sorted(lh[i] for i in ids if i not in pasan and lh.get(i))
    k["lineas_pasan_mediana"] = str(a[len(a) // 2]) if a else "—"
    k["lineas_fallan_mediana"] = str(b[len(b) // 2]) if b else "—"
    k["lineas_pasan_max"] = str(a[-1]) if a else "—"
    # ejemplos de las fórmulas
    k["ej_passk_n3_c1_k2"] = coma(pass_k(3, 1, 2), 3)
    k["ej_ingenuo_n3_c1_k2"] = coma(1 - (1 - 1 / 3) ** 2, 3)
    k["ej_wilson_0_50"] = f"{pct(wilson(0, 50)[0], 1)} – {pct(wilson(0, 50)[1], 1)}"
    k["ej_wilson_5_50"] = f"{pct(wilson(5, 50)[0], 1)} – {pct(wilson(5, 50)[1], 1)}"
    k["ej_wald_5_50"] = f"{pct(wald(5, 50)[0], 1)} – {pct(wald(5, 50)[1], 1)}"
    k["ej_regla3_50"] = pct(3 / 50, 1)
    k["ej_indep_01_4"] = pct(independiente(0.1, 4), 1)
    k["ej_en_01_01"] = coma(intentos_esperados(0.1, 0.1, 4), 2)
    # soluciones de los ejercicios numéricos
    cs = (0, 1, 3)
    for kk in (1, 2, 3):
        v = [C_pk(3, c, kk) for c in cs]
        k[f"e4_k{kk}"] = ", ".join(coma(x, 3) for x in v)
        k[f"e4_media{kk}"] = coma(sum(v) / 3, 3)
    k["e4_ingenuo"] = ", ".join(coma(1 - (1 - c / 3) ** 2, 3) for c in cs)
    k["e4_ingenuo_media"] = coma(sum(1 - (1 - c / 3) ** 2 for c in cs) / 3, 3)
    for x in (7, 12):
        lo, hi = wilson(x, 52)
        k[f"e5_wilson_{x}"] = f"{pct(lo, 1)} – {pct(hi, 1)}"
        lo, hi = wald(x, 52)
        k[f"e5_wald_{x}"] = f"{pct(lo, 1)} – {pct(hi, 1)}"
        k[f"e5_p_{x}"] = pct(x / 52, 1)
    p, q, RR, tg, tb = 0.08, 0.05, 4, 15, 5
    k["e6_p4"] = pct(reparacion(p, q, RR), 1)
    k["e6_en"] = coma(intentos_esperados(p, q, RR), 2)
    k["e6_t"] = coma(intentos_esperados(p, q, RR) * (tg + tb) / reparacion(p, q, RR), 0) + " s"
    k["e6_p4_ind"] = pct(independiente(p, RR), 1)
    k["e6_en_ind"] = coma(intentos_esperados(p, p, RR), 2)
    k["e6_t_ind"] = coma(intentos_esperados(p, p, RR) * (tg + tb) / independiente(p, RR), 0) + " s"
    k["e7_n95"] = coma(math.log(0.05) / math.log(15 / 16), 1)
    k["e7_n95_ent"] = str(math.ceil(math.log(0.05) / math.log(15 / 16)))
    k["e7_dif"] = coma(((1 << 16) - 1) * 16)
    k["e7_lim"] = coma(1 << 19)
    k["e7_lim2"] = coma(1 << 20)
    k["e7_bits"] = str(16 + 4 + 1)
    for nom, cl in (("17-e8-media-exp-k", "e8"), ("17-e9-media-exp-carga", "e9")):
        f = REPO / "evidencia" / f"{nom}.json"
        if f.exists():
            si = json.loads(f.read_text(encoding="utf-8")).get("sintesis", {})
            if "ecp5" in si:
                r = si["ecp5"]["recursos"]
                k[f"{cl}_lut_ecp5"], k[f"{cl}_acarreo_ecp5"] = str(r["lut"]), str(r["acarreo"])
                k[f"{cl}_ff_ecp5"] = str(r["ff"])
                k[f"{cl}_fmax_ecp5"] = coma(si["ecp5"]["fmax_mhz"], 0) + " MHz"
            if "kria" in si:
                k[f"{cl}_lut_kria"] = str(si["kria"]["recursos"]["lut"])
    # clasificador validado con mutantes
    cl = json.loads((REPO / "evidencia" / "17-clasificador.json").read_text(encoding="utf-8"))
    k["mutantes_n"] = str(len(cl))
    k["mutantes_aciertos"] = str(sum(v["acierta"] for v in cl.values()))
    # síntesis de 17a
    ev = json.loads((REPO / "evidencia" / "17a-media-exp.json").read_text(encoding="utf-8"))
    s = ev.get("sintesis", {})
    if "ecp5" in s:
        k["a_lut_ecp5"] = str(s["ecp5"]["recursos"]["lut"])
        k["a_fmax_ecp5_num"] = coma(s["ecp5"]["fmax_mhz"], 0)
        k["a_ff_ecp5"] = str(s["ecp5"]["recursos"]["ff"])
        k["a_acarreo_ecp5"] = str(s["ecp5"]["recursos"]["acarreo"])
        k["a_fmax_ecp5"] = coma(s["ecp5"]["fmax_mhz"], 0) + " MHz" if s["ecp5"].get("fmax_mhz") else "—"
    if "ice40" in s:
        k["a_lut_ice40"] = str(s["ice40"]["recursos"]["lut"])
        k["a_fmax_ice40"] = coma(s["ice40"]["fmax_mhz"], 0) + " MHz" if s["ice40"].get("fmax_mhz") else "—"
    if "kria" in s:
        k["a_kria_obj"] = f"{s['kria']['objetivo_mhz']} MHz"
        k["a_kria_wns"] = coma(s["kria"]["wns_ns"], 3) + " ns" if s["kria"].get("wns_ns") is not None else "—"
        k["a_kria_lut"] = str(s["kria"]["recursos"]["lut"])
    sims = ev["simulacion"]
    k["a_pruebas"] = str(sum(v["pasan"] for v in sims.values()))
    # el propio 17a en el experimento
    e17 = [e for e in EJEC if e["id"] == "17a-media-exp"]
    k["a_ia_ejec"] = str(len(e17))
    k["a_ia_pasa1"] = str(sum(e["intento_pasa"] == 1 for e in e17))
    k["a_ia_pasaf"] = str(sum(bool(e["intento_pasa"]) for e in e17))
    k["a_ia_tipos1"] = ", ".join(f"{t} {c}" for t, c in Counter(e["tipo_1"] for e in e17 if e["tipo_1"]).most_common())
    return k


if __name__ == "__main__":
    print(json.dumps(claves(), ensure_ascii=False, indent=1))
