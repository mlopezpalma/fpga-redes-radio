"""Cifras del capítulo 11 (HLS): {=cap11.clave}.

Salen de los informes de Vitis HLS 2024.2 (evidencia/11-hls-fir.json, 11-hls-barrido.json y 11-hls-e9.json, los
escribe hdl/11a-fir-hls/hls/sintetiza.py), del banco (evidencia/11a-fir-hls.json, soluciones 11-e9 y 11-e10), de la
traza evidencia/trazas/11a-fir-hls-caudal.json y del modelo hdl/11a-fir-hls/modelo.py. figuras/11_*.py usan las
funciones de aquí.

Uso: python calculos/cap11.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_11", REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MOD = _modelo("hdl/11a-fir-hls")


def coma(v, dec=2):
    if isinstance(v, int):
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):.{dec}f}".replace(".", ",")
    return ("−" if v < 0 else "") + s


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def barrido():
    return {k: v for k, v in evidencia("11-hls-barrido").items() if isinstance(v, dict)}


def bucles():
    """(nombre, T, II, D, latencia del informe) de cada bucle segmentado del barrido."""
    out = []
    for k, v in barrido().items():
        for nb, b in v["bucles"].items():
            if "PipelineII" in b and b["TripCount"] > 1:
                out.append((f"{k}/{nb}", b["TripCount"], b["PipelineII"], b["PipelineDepth"], b["Latency"]))
    return out


def latencia_bucle(T, II, D):
    """{eq:latencia-bucle}: ciclos desde que empieza la primera iteración hasta que acaba la última."""
    return (T - 1) * II + D


def aceleracion(T, II, D):
    """{eq:aceleracion}: sin segmentar, T·D ciclos; segmentado, (T−1)·II + D."""
    return T * D / latencia_bucle(T, II, D)


def etapas_fadd(v):
    """Latencia del sumador de coma flotante: el nombre del módulo lleva sus etapas (fadd_…_32_8_… = 8)."""
    for m in v["modulos"]:
        g = re.search(r"fadd_32ns_32ns_32_(\d+)_", m)
        if g:
            return int(g.group(1)) - 1   # el informe cuenta la etapa de entrada; la latencia es una menos
    return None


def flotante():
    """[(MHz, II medido, latencia λ del fadd, λ·T en ns)] del producto escalar en coma flotante."""
    b = barrido()
    out = []
    for f in (100, 200, 300, 400):
        v = b[f"float-{f}"]
        lam = etapas_fadd(v)
        out.append((f, v["bucles"]["bucle"]["PipelineII"], lam, lam * 1000 / f))
    return out


def parciales():
    b = barrido()
    return [(k, b[f"floatk-{k}"]["bucles"]["bucle"]["PipelineII"], b[f"floatk-{k}"]) for k in (1, 2, 4, 8)]


def unroll():
    b = barrido()
    out = []
    for u in (1, 2, 4, 8):
        sin = b[f"int-u{u}"]
        con = b[f"int-u{u}-parte"] if u > 1 else sin
        out.append((u, sin["bucles"]["bucle"]["PipelineII"], con["bucles"]["bucle"]["PipelineII"],
                    sin["latencia_ciclos"], con["latencia_ciclos"], sin["recursos"]["dsp"], con["recursos"]["dsp"]))
    return out


def compartir():
    b = barrido()
    return [(ii, b[f"fir-ii{ii}"]["recursos"], b[f"fir-comp{ii}"]["recursos"] if ii > 1 else b["fir-ii1"]["recursos"])
            for ii in (1, 2, 4, 8, 16)]


def cifras():
    r = {}
    fir = evidencia("11-hls-fir")
    b = barrido()
    N = MOD.N
    r["n"] = str(N)
    r["mhz"] = f"{fir['mhz']} MHz"
    r["periodo"] = coma(1000 / fir["mhz"], 2) + " ns"
    r["ii"] = str(fir["intervalo"])
    r["lat"] = str(fir["latencia_ciclos"])
    r["lat_ns"] = coma(fir["latencia_ciclos"] * 1000 / fir["mhz"], 1) + " ns"
    r["est_ns"] = coma(fir["periodo_estimado_ns"], 3) + " ns"
    for k, v in fir["recursos"].items():
        r[f"hls_{k}"] = coma(v)
    r["csim_n"] = coma(fir["csim"]["muestras"])
    r["csim_err"] = str(fir["csim"]["errores"])
    c = fir["cosim"]["fila"]   # RTL, estado, latencia min/media/max, intervalo min/medio/max, ciclos totales
    r["cosim_lat"] = c[2]
    r["cosim_lat_max"] = c[4]
    r["cosim_ii"] = c[6]
    r["cosim_total"] = coma(int(c[8]))
    r["cosim_estado"] = "pasa" if fir["cosim"]["pasa"] else "falla"
    r["caudal"] = coma(fir["mhz"] / fir["intervalo"], 0) + " millones de muestras por segundo"
    r["gmac"] = coma(N * fir["mhz"] / fir["intervalo"] / 1000, 1) + " GMAC/s"
    r["dsp_tipos"] = str(sum(1 for m in fir["modulos"] if re.search(r"_(mac|am|ama)_", m)))
    r["mods_mul"] = str(sum(1 for m in fir["modulos"] if "_mul_" in m))
    # sin segmentar
    s = b["fir-sec"]
    r["sec_ii"] = str(s["intervalo"])
    r["sec_lat"] = str(s["latencia_ciclos"])
    r["sec_desp"] = str(s["bucles"]["desplaza"]["Latency"])
    r["sec_suma"] = str(s["bucles"]["suma"]["Latency"])
    r["sec_suma_it"] = str(s["bucles"]["suma"]["IterationLatency"])
    r["sec_desp_it"] = str(s["bucles"]["desplaza"]["IterationLatency"])
    r["sec_dsp"] = coma(s["recursos"]["dsp"])
    r["sec_lut"] = coma(s["recursos"]["lut"])
    r["sec_ff"] = coma(s["recursos"]["ff"])
    r["mejora_sec"] = str(s["intervalo"] // fir["intervalo"])
    # fórmula de la latencia del bucle frente al informe
    bs = bucles()
    dif = sorted({lat - latencia_bucle(T, ii, D) for _, T, ii, D, lat in bs})
    r["n_bucles"] = str(len(bs))
    r["dif_bucle"] = coma(dif[0]) if len(dif) == 1 else "/".join(coma(d) for d in dif)
    # aceleración: ejemplo D = 17 (fadd a 300 MHz con K = 8)
    v8 = b["floatk-8"]["bucles"]["bucle"]
    r["k8_T"], r["k8_D"] = str(v8["TripCount"]), str(v8["PipelineDepth"])
    r["k8_lat"] = str(v8["Latency"])
    r["k8_formula"] = str(latencia_bucle(v8["TripCount"], v8["PipelineII"], v8["PipelineDepth"]))
    r["k8_acel"] = coma(aceleracion(v8["TripCount"], 1, v8["PipelineDepth"]), 1)
    # coma flotante: el II lo fija la recurrencia
    fl = flotante()
    for f, ii, lam, ns in fl:
        r[f"fl_ii_{f}"] = str(ii)
        r[f"fl_lam_{f}"] = str(lam)
        r[f"fl_ns_{f}"] = coma(ns, 1) + " ns"
        r[f"fl_lat_{f}"] = coma(b[f"float-{f}"]["latencia_ciclos"])
        r[f"fl_us_{f}"] = coma(b[f"float-{f}"]["latencia_ciclos"] / f, 2) + " µs"
    ns = [x[3] for x in fl]
    r["fl_ns_min"], r["fl_ns_max"] = coma(min(ns), 1) + " ns", coma(max(ns), 1) + " ns"
    pk = parciales()
    for k, ii, v in pk:
        r[f"k_ii_{k}"] = str(ii)
        r[f"k_lat_{k}"] = coma(v["latencia_ciclos"])
        r[f"k_lut_{k}"] = coma(v["recursos"]["lut"])
    red = b["floatk-8"]["bucles"]
    r["k8_red"] = str(next(x["Latency"] for n, x in red.items() if n != "bucle"))
    r["k8_red_ii"] = str(next(x["PipelineII"] for n, x in red.items() if n != "bucle"))
    r["k8_bucle"] = str(red["bucle"]["Latency"])
    r["k_ganancia"] = coma(b["float-300"]["latencia_ciclos"] / b["floatk-8"]["latencia_ciclos"], 1)
    # puertos de memoria
    for u, ii_s, ii_p, lat_s, lat_p, dsp_s, dsp_p in unroll():
        r[f"u{u}_ii"], r[f"u{u}_ii_p"] = str(ii_s), str(ii_p)
        r[f"u{u}_lat"], r[f"u{u}_lat_p"] = str(lat_s), str(lat_p)
        r[f"u{u}_dsp"] = str(dsp_p)
    # compartir multiplicadores
    for ii, sin, con in compartir():
        r[f"ii{ii}_dsp"] = str(sin["dsp"])
        r[f"comp{ii}_dsp"] = str(con["dsp"])
        r[f"comp{ii}_lut"] = coma(con["lut"])
        r[f"ii{ii}_lut"] = coma(sin["lut"])
    # banco y síntesis
    ev = evidencia("11a-fir-hls")
    r["pruebas"] = str(next(iter(ev["simulacion"].values()))["pasan"])
    for fam, x in ev.get("sintesis", {}).items():
        if "recursos" in x:
            for rec, val in x["recursos"].items():
                r[f"{rec}_{fam}"] = coma(val) if isinstance(val, int) else coma(float(val), 1)
        if x.get("fmax_mhz") and fam in ("ice40", "ecp5"):
            r[f"fmax_{fam}"] = coma(x["fmax_mhz"], 0) + " MHz"
        if fam == "kria" and "wns_ns" in x:
            r["wns_kria"] = coma(x["wns_ns"], 3) + " ns"
            r["objetivo_kria"] = f"{x['objetivo_mhz']} MHz"
            r["cumple_kria"] = "cumple" if x["cumple"] else "no cumple"
    k = ev["sintesis"].get("kria", {}).get("recursos", {})
    if k:
        r["dif_lut"] = coma(100 * (k["lut"] - fir["recursos"]["lut"]) / fir["recursos"]["lut"], 0) + " %"
        r["dif_ff"] = coma(100 * (k["ff"] - fir["recursos"]["ff"]) / fir["recursos"]["ff"], 0) + " %"
    # traza: latencia de la primera muestra en el banco
    def lat_traza(nombre):
        """Muestra k: tras el flanco k. Las entradas cambian en la bajada anterior, así que el flanco k acepta un
        dato si x_valido[k] y x_listo[k − 1] (el listo que había antes del flanco)."""
        t = json.loads((REPO / "evidencia" / "trazas" / f"{nombre}.json").read_text())["datos"]
        ent = next(i for i in range(1, len(t["x_valido"])) if t["x_valido"][i] and t["x_listo"][i - 1])
        sal = next(i for i, v in enumerate(t["y_valido"]) if v)
        return ent, sal
    ent, sal = lat_traza("11a-fir-hls-caudal")
    r["traza_ent"], r["traza_sal"], r["traza_lat"] = str(ent), str(sal), str(sal - ent)
    ent, sal = lat_traza("11-e10-fir-mano-caudal")
    r["e10_lat"] = str(sal - ent)
    # soluciones
    for nom, d in (("e9", "11-e9-fir-ii2"), ("e10", "11-e10-fir-mano")):
        p = REPO / "evidencia" / f"{d}.json"
        if p.exists():
            s = json.loads(p.read_text())["sintesis"]
            for fam in ("kria", "ecp5"):
                if fam in s and "recursos" in s[fam]:
                    for rec, val in s[fam]["recursos"].items():
                        r[f"{nom}_{rec}_{fam}"] = coma(val) if isinstance(val, int) else coma(float(val), 1)
            if "kria" in s and "cumple" in s["kria"]:
                r[f"{nom}_cumple"] = "cumple" if s["kria"]["cumple"] else "no cumple"
    e9 = evidencia("11-hls-e9")
    r["e9_est_ns"] = coma(e9["periodo_estimado_ns"], 3) + " ns"
    k9 = json.loads((REPO / "evidencia" / "11-e9-fir-ii2.json").read_text())["sintesis"].get("kria", {})
    if "wns_ns" in k9:
        r["e9_wns"] = coma(k9["wns_ns"], 3) + " ns"
        r["e9_fmax"] = coma(k9["fmax_mhz"], 0) + " MHz"
    r["e9_hls_dsp"], r["e9_hls_lut"] = str(e9["recursos"]["dsp"]), coma(e9["recursos"]["lut"])
    r["e9_lat"], r["e9_ii"] = str(e9["latencia_ciclos"]), str(e9["intervalo"])
    # líneas de código (sin vacías ni solo comentario)
    def lineas(*rutas):
        n = 0
        for ruta in rutas:
            for l in (REPO / ruta).read_text(encoding="utf-8").splitlines():
                n += bool(l.strip()) and not l.strip().startswith(("//", "--"))
        return n
    r["lin_cpp"] = str(lineas("hdl/11a-fir-hls/hls/fir.cpp", "hdl/11a-fir-hls/hls/fir.h"))
    r["lin_gen"] = coma(lineas(*[f"hdl/11a-fir-hls/rtl/hls/{f}" for f in fir["rtl"] if f.endswith(".v")]))
    r["lin_mano"] = str(lineas("soluciones/11-e10-fir-mano/rtl/fir_mano.v"))
    # coeficientes y modelo
    r["coef_suma"] = coma(sum(MOD.COEF))
    r["coef_max"] = coma(max(MOD.COEF))
    r["bits_acc"] = str(2 * MOD.B + math.ceil(math.log2(N)))
    # ejercicios
    r["ej_lat_1000"] = coma(latencia_bucle(1000, 1, 12))
    r["ej_lat_1000_ii3"] = coma(latencia_bucle(1000, 3, 12))
    r["ej_acel_lim"] = coma(12 / 3, 1)
    r["ej5_s1"] = coma(aceleracion(1000, 1, 12), 2)
    r["ej5_s3"] = coma(aceleracion(1000, 3, 12), 2)
    r["ej_ii_rec"] = str(math.ceil(9 / 2))
    r["ej_ii_res"] = str(math.ceil(6 / 2))
    r["ej_t_fadd"] = coma(7 * 1000 / 300, 1) + " ns"
    r["ej_ii_500"] = str(math.ceil(7 * 1000 / 300 / 2))
    r["ej_caudal_500"] = coma(500 / math.ceil(7 * 1000 / 300 / 2), 1) + " millones de sumas por segundo"
    r["ej_caudal_300"] = coma(300 / 7, 1) + " millones de sumas por segundo"
    r["ej8_caudal2"] = coma(fir["mhz"] / 2, 0) + " millones de muestras por segundo"
    r["ej8_gmac2"] = coma(N * fir["mhz"] / 2 / 1000, 1) + " GMAC/s"
    r["ej8_dsp"] = str(math.ceil(64 / 4))
    sa = sum(abs(c) for c in MOD.COEF)
    r["ej4_sumabs"] = coma(sa)
    r["ej4_max"] = coma(sa * 2 ** 15)
    r["ej4_bits"] = str(math.ceil(math.log2(sa * 2 ** 15)) + 1)
    r["ej4_ganancia"] = coma(sa / 2 ** 15, 3)
    import numpy as np
    a, b, c = np.float32(1e8), np.float32(-1e8), np.float32(1)
    r["ej11_izq"] = coma(float((a + b) + c), 0)
    r["ej11_der"] = coma(float(a + (b + c)), 0)
    r["ej11_ulp"] = coma(float(np.spacing(np.float32(1e8))), 0)
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
