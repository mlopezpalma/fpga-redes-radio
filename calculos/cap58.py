"""Cifras del capítulo 58 (Vitis AI y la DPU en Kria): {=cap58.clave}.

Fuentes de los datos que no salen de un cálculo (verificadas el 2026-12-19):
  - AMD PG338 (DPUCZDX8G for Zynq UltraScale+ MPSoCs): paralelismos PP, ICP y OCP y operaciones
    pico por ciclo de B512 a B4096; DSP de cada arquitectura (tabla de recursos). Ver ARQ.
  - AMD DS987 (Kria K26 SOM): DDR4 de 64 bits a 2400 Mb/s (los mismos datos que calculos/cap52.py).
  - Vitis AI Model Zoo (Vitis AI 3.5): ResNet-50 en la KV260 con B4096 a 300 MHz. Ver ZOO.
  - AMD WP486 v1.0.1 (2017): dos MAC de 8 bits con un operando común en un DSP48E2.
El modelo de ciclos de la DPU ({eq:ciclos}) es una HIPÓTESIS del capítulo: reparte cada convolución
en bloques de PP píxeles × ICP canales de entrada × OCP canales de salida, uno por ciclo; no es el
planificador real de AMD. La red de ResNet-50 se genera aquí (torchvision, versión 1.5).
El resto sale del modelo de 58a (hdl/58a-mac-doble/modelo.py) y de la evidencia del banco.

Uso: python calculos/cap58.py → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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

# ---------------------------------------------------------------- datos con fuente
# PG338: arquitectura → (PP, ICP, OCP, DSP). Operaciones pico por ciclo = 2·PP·ICP·OCP.
# DSP: tabla de recursos de PG338 v4.1 (ZCU102, poca RAM, «high DSP usage», reloj doble en los DSP).
ARQ = {
    "B512": (4, 8, 8, 118), "B800": (4, 10, 10, 166), "B1024": (8, 8, 8, 230),
    "B1152": (4, 12, 12, 222), "B1600": (8, 10, 10, 326), "B2304": (8, 12, 12, 438),
    "B3136": (8, 14, 14, 566), "B4096": (8, 16, 16, 710),
}
# PG338 v4.1: BRAM36 de la versión con BRAM (ZCU102) y URAM de la versión con UltraRAM (ZCU104), poca RAM
BRAM_ARQ = {"B512": 72, "B800": 90, "B1024": 104, "B1152": 121, "B1600": 126, "B2304": 165, "B3136": 208,
            "B4096": 255}
URAM_ARQ = {"B512": 18, "B800": 40, "B1024": 26, "B1152": 44, "B1600": 56, "B2304": 60, "B3136": 64,
            "B4096": 68}
K26_BRAM36, K26_URAM = 144, 64                  # DS987 (los mismos datos que calculos/cap52.py)
SMARTCAM = {"lut": 45433, "bram": 67, "dsp": 548, "uram": 44}   # kria-apps-docs, smartcam 2022.1, B3136
F_DPU = 300e6                                   # KV260: B4096 a 300 MHz (Kria apps)
K26_DDR_BITS, K26_DDR_MTS = 64, 2400            # DS987
BETA = K26_DDR_BITS / 8 * K26_DDR_MTS * 1e6     # bytes/s, techo teórico
K26_DSP = 1248                                  # DS987
# Vitis AI Model Zoo 3.0 (ModelZoo_VAI3.0_Github.xlsx): KV260 con 1 × B4096 a 300 MHz, fps de extremo a
# extremo con un hilo y con varios; pt_resnet50 (8,2 GOPs).
ZOO = {"r50_1": 85.51, "r50_n": 89.34, "r50_gops": 8.2}


def _modelo():
    spec = importlib.util.spec_from_file_location("modelo_58a", REPO / "hdl/58a-mac-doble/modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


M = _modelo()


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


# ---------------------------------------------------------------- fórmulas del capítulo
def pico(arq, f=F_DPU):
    """{eq:pico}: operaciones por segundo (una MAC = 2 operaciones)."""
    pp, icp, ocp, _ = ARQ[arq]
    return 2 * pp * icp * ocp * f


def ciclos_conv(capa, arq):
    """{eq:ciclos}: ciclos de una convolución en bloques de PP × ICP × OCP."""
    k, ci, co, ho, wo = capa["k"], capa["ci"], capa["co"], capa["ho"], capa["wo"]
    pp, icp, ocp, _ = ARQ[arq]
    return math.ceil(ci / icp) * math.ceil(co / ocp) * math.ceil(wo / pp) * ho * k * k


def macs(capa):
    return capa["k"] ** 2 * capa["ci"] * capa["co"] * capa["ho"] * capa["wo"]


def eficiencia(capa, arq):
    pp, icp, ocp, _ = ARQ[arq]
    return macs(capa) / (ciclos_conv(capa, arq) * pp * icp * ocp)


def bytes_capa(capa):
    """Tráfico mínimo con datos de 8 bits: pesos, entrada y salida, una vez cada uno."""
    return (capa["k"] ** 2 * capa["ci"] * capa["co"] + capa["hi"] * capa["wi"] * capa["ci"]
            + capa["ho"] * capa["wo"] * capa["co"])


def tiempo_capa(capa, arq, f=F_DPU, beta=BETA):
    """{eq:tiempo}: el mayor del cómputo (ciclos de la DPU) y del tráfico con la DDR."""
    return max(ciclos_conv(capa, arq) / f, bytes_capa(capa) / beta)


def tiempo_red(red, arq, f=F_DPU, beta=BETA):
    return sum(tiempo_capa(c, arq, f, beta) for c in red)


# ---------------------------------------------------------------- redes
def conv(nombre, k, s, ci, co, hi, wi):
    p = k // 2
    ho, wo = (hi + 2 * p - k) // s + 1, (wi + 2 * p - k) // s + 1
    return {"nombre": nombre, "k": k, "s": s, "ci": ci, "co": co, "hi": hi, "wi": wi, "ho": ho, "wo": wo}


def resnet50():
    """Convoluciones y la capa final de ResNet-50 (torchvision v1.5) con entrada de 224 × 224."""
    red = [conv("conv1", 7, 2, 3, 64, 224, 224)]
    h, ci = 56, 64                                          # tras el max-pool de 3 × 3
    for etapa, (bloques, ancho) in enumerate([(3, 64), (4, 128), (6, 256), (3, 512)]):
        for b in range(bloques):
            s = 2 if (b == 0 and etapa > 0) else 1
            n = f"e{etapa + 2}b{b + 1}"
            red.append(conv(n + "a", 1, 1, ci, ancho, h, h))
            red.append(conv(n + "b", 3, s, ancho, ancho, h, h))
            ho = red[-1]["ho"]
            red.append(conv(n + "c", 1, 1, ancho, 4 * ancho, ho, ho))
            if b == 0:
                red.append(conv(n + "d", 1, s, ci, 4 * ancho, h, h))
            ci, h = 4 * ancho, ho
    red.append(conv("fc", 1, 1, 2048, 1000, 1, 1))
    return red


def red_digitos():
    """La red del capítulo 53: 784 → 32 → 10, como convoluciones 1 × 1 de un píxel."""
    return [conv("densa1", 1, 1, 784, 32, 1, 1), conv("densa2", 1, 1, 32, 10, 1, 1)]


# ---------------------------------------------------------------- cuantificación en potencias de dos
def perdida_pot2(r):
    """{eq:pot2}: dB de SQNR que se pierden al subir la escala s a la potencia de dos siguiente."""
    return 20 * math.log10(2 ** math.ceil(math.log2(r)) / r)


# ---------------------------------------------------------------- empaquetado (58a)
def error_ingenuo(n, muestras=20000, semilla=52):
    """Fracción de grupos de n productos en que la extracción sin corrección falla en S1."""
    rng = random.Random(semilla)
    mal = 0
    for _ in range(muestras):
        a = [rng.randrange(-128, 128) for _ in range(n)]
        w1 = [rng.randrange(-128, 128) for _ in range(n)]
        w2 = [rng.randrange(-128, 128) for _ in range(n)]
        P = sum(M.empaqueta(x, y) * z for x, y, z in zip(w1, w2, a))
        mal += M.separa_ingenua(P) != M.separa(P)
    return mal / muestras


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # paralelismo y pico
    for arq, (pp, icp, ocp, dsp) in ARQ.items():
        a = arq.lower()
        r[f"mac_{a}"] = coma(pp * icp * ocp)
        r[f"pico_{a}"] = coma(pico(arq) / 1e9, 1) + "·10⁹ op/s"
        if dsp:
            r[f"dsp_{a}"] = coma(dsp)
            r[f"mac_dsp_{a}"] = coma(pp * icp * ocp / dsp, 2)
    r["mac_dsp_max"] = coma(max(a[0] * a[1] * a[2] / a[3] for a in ARQ.values()), 2)
    r["mac_dsp_min"] = coma(min(a[0] * a[1] * a[2] / a[3] for a in ARQ.values()), 2)
    for arq in ARQ:
        a = arq.lower()
        r[f"bram_{a}"] = coma(BRAM_ARQ[arq])
        r[f"uram_{a}"] = coma(URAM_ARQ[arq])
        r[f"fdsp_{a}"] = pct(ARQ[arq][3] / K26_DSP, 0)
        r[f"mb_bram_{a}"] = coma(BRAM_ARQ[arq] * 36 * 1024 / 8 / 2**20, 2) + " MB"
    r["k26_bram"] = coma(K26_BRAM36)
    r["k26_uram"] = coma(K26_URAM)
    r["k26_dsp"] = coma(K26_DSP)
    r["mb_k26_bram"] = coma(K26_BRAM36 * 36 * 1024 / 8 / 2**20, 2) + " MB"
    r["mb_k26_uram"] = coma(K26_URAM * 288 * 1024 / 8 / 2**20, 2) + " MB"
    r["sc_dsp"] = coma(SMARTCAM["dsp"])
    r["sc_bram"] = coma(SMARTCAM["bram"])
    r["sc_uram"] = coma(SMARTCAM["uram"])
    r["sc_mb"] = coma((SMARTCAM["bram"] * 36 + SMARTCAM["uram"] * 288) * 1024 / 8 / 2**20, 2) + " MB"
    r["sc_fdsp"] = pct(SMARTCAM["dsp"] / K26_DSP, 0)
    r["pico_b3136"] = coma(pico("B3136") / 1e9, 1) + "·10⁹ op/s"
    r["f_dpu"] = coma(F_DPU / 1e6, 0) + " MHz"
    r["beta"] = coma(BETA / 1e9, 1) + " GB/s"
    r["codo_b4096"] = coma(pico("B4096") / BETA, 0) + " op/B"
    # ResNet-50
    red = resnet50()
    mac = sum(macs(c) for c in red)
    r["r50_capas"] = coma(len(red))
    r["r50_gmac"] = coma(mac / 1e9, 2) + "·10⁹"
    r["r50_gop"] = coma(2 * mac / 1e9, 2) + "·10⁹"
    r["r50_mpesos"] = coma(sum(c["k"] ** 2 * c["ci"] * c["co"] for c in red) / 1e6, 1) + "·10⁶"
    for arq in ARQ:
        a = arq.lower()
        ciclos = sum(ciclos_conv(c, arq) for c in red)
        pp, icp, ocp, _ = ARQ[arq]
        r[f"r50_eta_{a}"] = pct(mac / (ciclos * pp * icp * ocp))
        t = tiempo_red(red, arq)
        r[f"r50_t_{a}"] = coma(t * 1e3, 1) + " ms"
        r[f"r50_fps_{a}"] = coma(1 / t, 0) + " imágenes/s"
        r[f"r50_tcmp_{a}"] = coma(ciclos / F_DPU * 1e3, 1) + " ms"
    lim_mem = [c for c in red if bytes_capa(c) / BETA > ciclos_conv(c, "B4096") / F_DPU]
    r["zoo_r50_1"] = coma(ZOO["r50_1"], 1) + " imágenes/s"
    r["zoo_r50_n"] = coma(ZOO["r50_n"], 1) + " imágenes/s"
    r["zoo_r50_gops"] = coma(ZOO["r50_gops"], 1) + "·10⁹"
    r["zoo_ratio"] = coma(1 / tiempo_red(red, "B4096") / ZOO["r50_n"], 2)
    r["zoo_t_r50"] = coma(1e3 / ZOO["r50_n"], 1) + " ms"
    r["zoo_eta"] = pct(ZOO["r50_n"] * 2 * mac / pico("B4096"), 0)
    r["r50_n_mem_b4096"] = coma(len(lim_mem))
    r["r50_conv1_eta_b4096"] = pct(eficiencia(red[0], "B4096"))
    t1 = tiempo_capa(red[0], "B4096")
    r["r50_conv1_t_b4096"] = coma(t1 * 1e6, 0) + " µs"
    r["r50_conv1_frac_b4096"] = pct(t1 / tiempo_red(red, "B4096"), 0)
    r["r50_conv1_mac_frac"] = pct(macs(red[0]) / mac, 1)
    r["r50_fc_eta_b4096"] = pct(eficiencia(red[-1], "B4096"))
    # red de dígitos (capítulo 53)
    rd = red_digitos()
    for arq in ("B512", "B4096"):
        a = arq.lower()
        ciclos = sum(ciclos_conv(c, arq) for c in rd)
        pp, icp, ocp, _ = ARQ[arq]
        r[f"dig_ciclos_{a}"] = coma(ciclos)
        r[f"dig_eta_{a}"] = pct(sum(macs(c) for c in rd) / (ciclos * pp * icp * ocp))
        r[f"dig_tcmp_{a}"] = coma(ciclos / F_DPU * 1e6, 2) + " µs"
    r["dig_bytes"] = coma(sum(bytes_capa(c) for c in rd))
    r["dig_tmem"] = coma(sum(bytes_capa(c) for c in rd) / BETA * 1e6, 2) + " µs"
    # potencias de dos
    u = np.random.default_rng(52).uniform(0, 1, 200000)
    r["pot2_media"] = coma(float(np.mean(20 * np.log10(2 ** u))), 2) + " dB"
    r["pot2_max"] = coma(20 * math.log10(2), 2) + " dB"
    # empaquetado
    r["grupo_max"] = coma(M.grupo_max())
    r["bajo_max"] = coma((1 << 17) - 1)
    r["prod_max"] = coma(1 << 14)
    r["grupo8"] = coma(8 * (1 << 14))
    for n in (1, 7):
        r[f"ingenuo_{n}"] = pct(error_ingenuo(n), 0)
    # ejercicios
    c = conv("ej", 3, 1, 64, 64, 56, 56)
    for arq in ("B4096", "B2304"):
        a = arq.lower()
        r[f"ej6_ciclos_{a}"] = coma(ciclos_conv(c, arq))
        r[f"ej6_eta_{a}"] = pct(eficiencia(c, arq))
        r[f"ej6_tcmp_{a}"] = coma(ciclos_conv(c, arq) / F_DPU * 1e6, 1) + " µs"
    r["ej6_mac"] = coma(macs(c))
    r["ej6_bytes"] = coma(bytes_capa(c))
    r["ej6_tmem"] = coma(bytes_capa(c) / BETA * 1e6, 1) + " µs"
    r["ej6_int"] = coma(2 * macs(c) / bytes_capa(c), 0) + " op/B"
    r["ej4_c3"] = pct(3 / (16 * math.ceil(3 / 16)))
    r["ej4_cota3"] = pct(3 / (3 + 16 - 1))
    r["ej4_c17"] = pct(17 / (16 * math.ceil(17 / 16)))
    r["ej4_cota17"] = pct(17 / (17 + 16 - 1))
    r["ej2_int4"] = coma(((1 << 17) - 1) // (1 << 6))
    r["ej2_b20"] = coma(((1 << 19) - 1) // (1 << 14))
    r["leaky"] = coma(26 / 256, 7)
    r["leaky_err"] = pct(26 / 256 / 0.1 - 1, 3)
    r["leaky_y"] = coma((-1000 * 26 + 128) >> 8)
    r["leaky_ideal"] = coma(-1000 * 0.1, 1)
    # síntesis de 58a
    try:
        ev = json.loads((EVID / "58a-mac-doble.json").read_text(encoding="utf-8"))["sintesis"]
        for fam, s in ev.items():
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if s.get("fmax_mhz") and fam in ("ice40", "ecp5"):
                r[f"fmax_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
        k = ev.get("kria", {})
        if "wns_ns" in k:
            r["wns_kria"] = coma(k["wns_ns"], 2) + " ns"
            r["objetivo_kria"] = coma(k["objetivo_mhz"]) + " MHz"
            r["fmax_kria"] = coma(k["fmax_mhz"], 0) + " MHz"
            r["ff_dif_kria"] = coma(ev["ecp5"]["recursos"]["ff"] - k["recursos"]["ff"])
    except (FileNotFoundError, KeyError):
        pass
    try:
        e = json.loads((EVID / "58-e10-requant-segmentada.json").read_text(encoding="utf-8"))["sintesis"]
        r["e10_lat"] = "6"
        r["e10_wns_kria"] = coma(e["kria"]["wns_ns"], 2) + " ns"
        for fam in ("ice40", "ecp5"):
            r[f"e10_fmax_{fam}"] = coma(e[fam]["fmax_mhz"], 0) + " MHz"
            r[f"e10_ff_{fam}"] = coma(e[fam]["recursos"]["ff"])
    except (FileNotFoundError, KeyError):
        pass
    r.update(cifras_58b())
    return r


def _mhz(periodo_ns):
    return coma(1e3 / periodo_ns, 0) + " MHz"


def _hex(v):
    h = f"{int(v, 16):08X}"
    return "0x" + h[:-4] + "_" + h[-4:]


def cifras_58b():
    """58b: la DPU en un diseño de bloques de la KV260 (evidencia/58b-kv260.json, de construir.py).

    Vivado 2024.2 valida el diseño y genera la IP, pero la síntesis de la DPU se queda sin memoria con los topes
    de 8 y 14 GB: las cifras de recursos y de temporización salen de la estimación de la propia IP y de la
    construcción por el camino de Vitis que Manuel hizo en abril de 2024 (Vivado 2022.2), cuyos informes lee
    construir.py sin tocarlos («referencia_vitis_2024»)."""
    r = {}
    try:
        ev = json.loads((EVID / "58b-kv260.json").read_text(encoding="utf-8"))
    except FileNotFoundError:
        return r
    if ev.get("estado") != "memoria":
        return _58b_ok(ev)
    r["b_vivado"] = ev["vivado"]
    ip = dict(c.split(":", 1) for c in ev["dpu"].split(";") if ":" in c)
    r["b_ip_dsp"] = coma(int(ip["DSP Slice Count"]))
    r["b_ip_uram"] = coma(int(float(ip["Ultra-RAM Count"])))
    r["b_ip_bram"] = coma(float(ip["Block-RAM Count"]), 0)
    r["b_dsp_pg338"] = coma(ARQ["B4096"][3])
    # los dos intentos de síntesis
    for k, v in ev["intentos"].items():
        n = k.split("_")[-1]                                      # 8G, 14G
        r[f"b_tope_{n}"] = coma(v["tope_bytes"] / 2**30, 0) + " GiB"
        r[f"b_oom_{n}"] = coma(v["oom_kill"])
    d = ev["sintesis_ooc"]["kv260_dpu_dpu_0_synth_1"]
    r["b_ooc_fase"] = d["ultima_fase"].replace("Finished ", "")
    r["b_ooc_s"] = coma(d["s"]) + " s"
    r["b_ooc_pico"] = coma(d["pico_mb_vivado"] / 1024, 1) + " GB"
    r["b_ooc_proc"] = coma(int(d["procesos"]))
    r["b_ooc_ok"] = coma(sum(v["estado"] == "ok" for v in ev["sintesis_ooc"].values()))
    r["b_n_celdas"] = coma(len(ev["celdas"]))
    # direcciones
    for e, nom, off, rng in ev["direcciones"]:
        if nom == "SEG_dpu_reg0":
            r["b_dir_reg"] = _hex(off)
            r["b_rango_reg"] = coma(int(rng, 16) // 2**20) + " MiB"
    r["b_n_segs_dpu"] = coma(sum(1 for e, *_ in ev["direcciones"] if e.startswith("/dpu/DPU0_M_AXI")
                                 and _ and _[0].startswith("SEG_")))
    r["b_huella"] = ev["arch_json"]["fingerprint"]
    r["b_huella_argmax"] = ev["arch_json_intentos"]["fingerprint"]
    r.update(_vitis_2024(ev["referencia_vitis_2024"]))
    return r


def _58b_ok(ev):
    """58b llegó al bitstream: recursos, temporización, tiempos y memoria medidos aquí."""
    r = {"b_vivado": ev["vivado"]}
    ip = dict(c.split(":", 1) for c in ev["dpu"].split(";") if ":" in c)
    r["b_ip_dsp"] = coma(int(ip["DSP Slice Count"]))
    r["b_ip_uram"] = coma(int(float(ip["Ultra-RAM Count"])))
    r["b_ip_bram"] = coma(float(ip["Block-RAM Count"]), 0)
    r["b_dsp_pg338"] = coma(ARQ["B4096"][3])
    r["b_n_celdas"] = coma(len(ev["celdas"]))
    for rec in ("lut", "ff", "bram36", "uram", "dsp"):
        u = ev[rec]
        r[f"b_{rec}"] = coma(int(u["usado"])) if u["usado"] == int(u["usado"]) else coma(u["usado"], 1)
        r[f"b_{rec}_pct"] = pct(u["usado"] / u["disponible"], 0)
    bl = ev["bloques"]
    d = bl["dpu"]
    for rec in ("lut", "ff", "uram", "dsp"):
        r[f"b_dpu_{rec}"] = coma(d[rec])
    r["b_dpu_bram36"] = coma(d["bram36"], 1) if d["bram36"] % 1 else coma(int(d["bram36"]))
    r["b_dpu_frac_lut"] = pct(d["lut"] / ev["lut"]["usado"], 0)
    smc = [v for k, v in bl.items() if k.startswith("smc_")]
    r["b_smc_n"] = coma(len(smc))
    r["b_smc_lut"] = coma(sum(v["lut"] for v in smc))
    per, rel = ev["relojes_periodo_ns"], ev["relojes"]
    for corto, patron in (("dpu", "clk_dpu"), ("dsp", "clk_dsp"), ("reg", "clk_pl_0")):
        nombre = next(k for k in rel if patron in k)
        r[f"b_f_{corto}"] = _mhz(per[nombre])
        r[f"b_wns_{corto}"] = coma(rel[nombre]["wns_ns"], 3) + " ns"
        r[f"b_whs_{corto}"] = coma(rel[nombre]["whs_ns"], 3) + " ns"
    f = ev["fases"]
    r["b_t_total"] = coma(ev["segundos_total"] / 60, 0) + " min"
    for k, v in f.items():
        if k.startswith("synth_design:") and "_dpu_dpu_0_" in k:
            r["b_t_synth_dpu"] = coma(v["s"] / 60, 1) + " min"
    r["b_t_ooc"] = coma(sum(v["s"] for k, v in f.items() if k.startswith("synth_design:")) / 60, 0) + " min"
    r["b_n_fallan"] = coma(sum(1 for v in rel.values() if v["wns_ns"] < 0))
    for paso in ("synth_design", "opt_design", "place_design", "route_design", "write_bitstream"):
        if paso in f:
            r[f"b_t_{paso.split('_')[0]}"] = coma(f[paso]["s"] / 60, 1) + " min"
    m = ev["memoria"].get("todo", {})
    r["b_mem_pico"] = coma(int(m["pico_bytes"]) / 2**30, 1) + " GiB"
    r["b_mem_tope"] = coma(int(m["tope"]) / 2**30, 0) + " GiB"
    for e, nom, off, rng in ev["direcciones"]:
        if nom == "SEG_dpu_reg0":
            r["b_dir_reg"] = _hex(off)
            r["b_rango_reg"] = coma(int(rng, 16) // 2**20) + " MiB"
    r["b_n_segs_dpu"] = coma(sum(1 for e, n, *_ in ev["direcciones"] if e.startswith("/dpu/DPU0_M_AXI")
                                 and n.startswith("SEG_")))
    r["b_huella"] = ev["arch_json"]["fingerprint"]
    # los intentos que murieron por memoria (8 y 14 GB, cuatro procesos de síntesis) y la huella con SAVE_ARGMAX
    try:
        it = json.loads((EVID / "58b-kv260-intentos.json").read_text(encoding="utf-8"))
        r["b_huella_argmax"] = it["arch_json_intentos"]["fingerprint"]
    except FileNotFoundError:
        pass
    # la misma construcción con la estrategia de implementación por defecto (comparación y ejercicio 15)
    try:
        df = json.loads((EVID / "58b-kv260-defecto.json").read_text(encoding="utf-8"))
    except FileNotFoundError:
        df = ev
    dper, drel = df["relojes_periodo_ns"], df["relojes"]
    for corto, patron in (("dpu", "clk_dpu"), ("dsp", "clk_dsp")):
        k = next(c for c in drel if patron in c)
        r[f"d_wns_{corto}"] = coma(drel[k]["wns_ns"], 3) + " ns"
    r["d_t_total"] = coma(df["segundos_total"] / 60, 0) + " min"
    r["d_t_route"] = coma(df["fases"]["route_design"]["s"] / 60, 1) + " min"
    # ejercicio 15: la frecuencia que permite la holgura de la construcción por defecto
    nombre = next(k for k in drel if "clk_dpu" in k)
    fmax = 1e3 / (dper[nombre] - drel[nombre]["wns_ns"])
    r["ej15_fmax"] = coma(fmax, 1) + " MHz"
    r["ej15_perdida"] = pct(1 - fmax * 1e6 / F_DPU, 1)
    r["ej15_pico"] = coma(pico("B4096", fmax * 1e6) / 1e9, 0) + "·10⁹ op/s"
    r.update(_vitis_2024(ev["referencia_vitis_2024"]))
    return r


def _vitis_2024(v):
    """La misma DPU por el camino de Vitis (Manuel, abril de 2024, Vivado 2022.2), implementada y rutada."""
    r = {}
    r["v_vivado"] = v["vivado"]
    for rec in ("lut", "ff", "bram36", "uram", "dsp"):
        r[f"v_dpu_{rec}"] = coma(v["dpu"][rec])
        r[f"v_{rec}"] = coma(int(v["total"][rec]))
    disp = {"lut": 117120, "ff": 234240, "bram36": K26_BRAM36, "uram": K26_URAM, "dsp": K26_DSP}   # «Available» del informe
    for rec, n in disp.items():
        r[f"k26_{rec}"] = coma(n)
        r[f"v_{rec}_pct"] = pct(v["total"][rec] / n, 0)
    r["v_dpu_frac_lut"] = pct(v["dpu"]["lut"] / v["total"]["lut"], 0)
    for corto, nombre in (("dpu", "clk_out1"), ("dsp", "clk_out2")):
        k = next(c for c in v["relojes"] if c.startswith(nombre))
        r[f"v_f_{corto}"] = _mhz(v["periodos_ns"][k])
        r[f"v_wns_{corto}"] = coma(v["relojes"][k]["wns_ns"], 3) + " ns"
        r[f"v_whs_{corto}"] = coma(v["relojes"][k]["whs_ns"], 3) + " ns"
    # ejercicio 13: dos núcleos B4096 (cada núcleo repite la DPU entera)
    for rec in ("dsp", "uram"):
        r[f"ej13_{rec}2"] = coma(2 * v["dpu"][rec])
        r[f"ej13_{rec}2_pct"] = pct(2 * v["dpu"][rec] / disp[rec], 0)
    r["ej13_lut2"] = coma(int(v["total"]["lut"]) + v["dpu"]["lut"])
    r["ej13_lut2_pct"] = pct((v["total"]["lut"] + v["dpu"]["lut"]) / disp["lut"], 0)
    # ejercicio 14: B1152 frente a B4096 (PG338)
    r["ej14_pico_ratio"] = coma(pico("B1152") / pico("B4096"), 3)
    r["ej14_dsp_ahorro"] = coma(ARQ["B4096"][3] - ARQ["B1152"][3])
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
