"""Cifras del capítulo 54 (Un motor de red programable): {=cap54.clave}.

Salen del diseño hdl/54a-motor-red (modelo.py: la red en enteros, el compilador, el modelo de tiempos y
las fórmulas del capítulo; redes.py: la red de 53a y la red grande; resultados.json, que escribe
entrena.py), de la evidencia del banco (evidencia/54-ciclos.json, que escriben tb/test_motor.py y
tb/test_precarga.py; evidencia/53-precision.json, los ciclos medidos de 53a) y de la síntesis
(evidencia/54a-motor-red.json; la lanza el Orquestador y, hasta entonces, esas claves dicen
«a sintetizar»).
Datos de los chips, con la fuente de los capítulos 52 y 53: ECP5 LFE5U-25, 56 EBR de 18 kbit y 28
multiplicadores (Lattice FPGA-DS-02012); GW2A-18, 46 BSRAM de 18 kbit (Gowin, ficha de Arora); iCE40
UP5K, 30 EBR de 4 kbit, 4 SPRAM de 256 kbit y 8 DSP (Lattice, ficha de iCE40 UltraPlus).
Las funciones de este módulo las usan también figuras/54_graficas.py y 54_figuras.py.

Uso: python calculos/cap54.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
DIS = REPO / "hdl" / "54a-motor-red"
EVI = REPO / "evidencia"
PENDIENTE = "a sintetizar"


def _mod(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MOD = _mod("modelo_54a", DIS / "modelo.py")
REDES = _mod("redes_54a", DIS / "redes.py")
RES = json.loads((DIS / "resultados.json").read_text())
P, T, D = MOD.P, MOD.T, 1 << MOD.AF
EBR_BITS = 18432
CHIPS = {"ice40": ("iCE40 UP5K", 30 * 4096), "gowin": ("GW2A-18", 46 * EBR_BITS),
         "ecp5": ("ECP5 25K", 56 * EBR_BITS)}
F_REF = 100e6          # reloj de referencia de las cuentas (el objetivo del banco)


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


# ---------------------------------------------------------------- redes y fórmulas
DIMS = {"53a": [(784, 32), (32, 10)], "grande": [(784, 256), (256, 128), (128, 10)]}


def pesos(dims):
    return sum(n * m for n, m in dims)


def eficiencia(dims, p=P, ciclos=None):
    """MAC útiles entre los ciclos de MAC disponibles, con los ciclos fijos de cada capa."""
    return pesos(dims) / (p * (ciclos or MOD.ciclos_calculo(dims, p)))


def bits_motor(p=P, fifo=D, aa=MOD.AA, ab=MOD.AB, ad=MOD.AD):
    """Memoria dentro del chip del motor: activaciones, FIFO, sesgos y descriptores (bits)."""
    return {"act": 8 * p * (1 << aa), "fifo": 8 * p * fifo, "sesgos": MOD.BACC * p * (1 << ab),
            "desc": 32 * 4 * (1 << ad)}


def bits_cableada(dims, p=P):
    """La red cableada de 53a: todos los pesos dentro del chip, en palabras de 8p bits."""
    return 8 * p * MOD.palabras(dims, p)


def bloques(ancho, prof, conf=((1, 16384), (2, 8192), (4, 4096), (9, 2048), (18, 1024), (36, 512))):
    """Bloques EBR de 18 kbit de la ECP5 para una memoria de prof × ancho (la mejor configuración)."""
    return min(-(-ancho // w) * -(-prof // dd) for w, dd in conf)


def bloques_motor(p=P, fifo=D):
    return {"act": bloques(8 * p, 1 << MOD.AA), "fifo": bloques(8 * p, fifo),
            "sesgos": p * bloques(MOD.BACC, 1 << MOD.AB)}


def fifo_necesaria(L, cada=1, rafaga=T, c=2):
    """La D más pequeña sin burbujas: D ≥ β(L + c) + T."""
    return math.ceil((L + c) / cada + rafaga)


def evidencia(nombre):
    f = EVI / f"{nombre}.json"
    return json.loads(f.read_text()) if f.exists() else {}


def medidas():
    return evidencia("54-ciclos")


def lam_medida(dims, ciclos):
    """λ efectiva: palabras entre los ciclos que tarda la parte de cálculo, ΣK + esperas."""
    K = MOD.palabras(dims)
    return K / (ciclos - MOD.ciclos_calculo(dims) + K)


# ---------------------------------------------------------------- todo
def cifras():
    r = {}
    r["P"], r["T"], r["D"] = str(P), str(T), str(D)
    r["zona_pal"] = str(MOD.ZONA)
    r["zona_bytes"] = coma(MOD.ZONA * P)
    r["nz"] = str(MOD.NZ)
    r["nd"] = str(1 << MOD.AD)
    r["c_desc"], r["c_drena"] = str(MOD.C_DESC), str(MOD.C_DRENA)
    r["c_capa"] = str(MOD.C_DESC + MOD.C_DRENA)
    # las dos redes
    for nombre, dims in DIMS.items():
        r[f"pesos_{nombre}"] = coma(pesos(dims))
        r[f"kib_{nombre}"] = coma(pesos(dims) / 1024, 1) + " KiB"
        r[f"kbit_{nombre}"] = coma(bits_cableada(dims) / 1024, 0) + " kbit"
        r[f"K_{nombre}"] = coma(MOD.palabras(dims))
        r[f"C_{nombre}"] = coma(MOD.ciclos_calculo(dims))
        r[f"efic_{nombre}"] = pct(eficiencia(dims))
        r[f"us_{nombre}"] = coma(MOD.ciclos_calculo(dims) / F_REF * 1e6, 1) + " µs"
        r[f"capas_{nombre}"] = str(len(dims))
    r["ciclos52a_rtl"] = coma(evidencia("53-precision").get("ciclos_por_imagen", [0])[0])
    r["dif_53a"] = str(MOD.ciclos_calculo(DIMS["53a"]) - evidencia("53-precision").get("ciclos_por_imagen", [0])[0])
    r["pesos_grande_bytes"] = coma(pesos(DIMS["grande"]))
    r["veces_grande"] = coma(pesos(DIMS["grande"]) / pesos(DIMS["53a"]), 1)
    r["seg_entrena"] = coma(RES["segundos_entrena"], 0) + " s"
    r["epocas"] = str(RES["epocas"])
    r["prec_float_g"] = pct(RES["prec_float"], 2)
    r["prec_entera_g"] = pct(RES["prec_entera"], 2)
    r["S_g"] = " y ".join(str(s) for s in RES["S"])
    for chip, (nom, bits) in CHIPS.items():
        r[f"kbit_{chip}"] = coma(bits / 1024, 0) + " kbit"
    r["veces_ecp5"] = coma(bits_cableada(DIMS["grande"]) / CHIPS["ecp5"][1], 1)
    # el banco
    ev = medidas()
    if "red_53a" in ev:
        e = ev["red_53a"]
        r["hw52_n"], r["hw52_ac"], r["hw52_ciclos"] = coma(e["imagenes"]), coma(e["aciertos"]), coma(e["ciclos"])
    if "red_grande" in ev:
        e = ev["red_grande"]
        r["hwg_n"], r["hwg_ac"], r["hwg_ciclos"] = coma(e["imagenes"]), coma(e["aciertos"]), coma(e["ciclos"])
        r["hwg_L"] = str(e["latencia"])
    err = []
    for nombre, clave in (("53a", "latencias_53a"), ("grande", "latencias_grande")):
        dims = DIMS[nombre]
        for f in ev.get(clave, []):
            L, cada, ci = f["latencia"], f["cada"], f["ciclos"]
            r[f"m_{nombre}_L{L}_c{cada}"] = coma(ci)
            r[f"b_{nombre}_L{L}_c{cada}"] = coma(f["burbujas"])
            r[f"f_{nombre}_L{L}_c{cada}"] = coma(int(round(MOD.ciclos_formula(dims, L, cada))))
            r[f"lm_{nombre}_L{L}_c{cada}"] = coma(lam_medida(dims, ci), 3)
            r[f"lf_{nombre}_L{L}_c{cada}"] = coma(MOD.lam(L, cada), 3)
            err.append(abs(MOD.ciclos_formula(dims, L, cada) / ci - 1))
    if err:
        r["err_formula"] = pct(max(err), 1)
    for f in ev.get("sin_precarga", []):
        L = f["latencia"]
        r[f"s_53a_L{L}"] = coma(f["ciclos"])
        r[f"sf_53a_L{L}"] = coma(int(round(MOD.ciclos_formula(DIMS["53a"], L, 1, fifo=T))))
    if "sin_precarga" in ev and "latencias_53a" in ev:
        con = {f["latencia"]: f["ciclos"] for f in ev["latencias_53a"] if f["cada"] == 1}
        sin = {f["latencia"]: f["ciclos"] for f in ev["sin_precarga"]}
        r["factor_L64"] = coma(sin[64] / con[64], 1)
        r["factor_L1"] = pct(sin[1] / con[1] - 1, 0)
        r["factor_L128"] = coma(sin[128] / con[128], 1)
    r["c_pide"] = "2"           # ciclos de la petición en rtl/motor.v: se registra y se acepta
    r["c_arranque"] = "7"       # del primer flanco de la entrada a la primera palabra con L = 0
    r["L_lim"] = str(D - T - 2)
    r["L_lim_512"] = str(512 - T - 2)
    K = [MOD.pasadas(m) * n for n, m in DIMS["grande"]]
    r["frac_capa1"] = pct(K[0] / sum(K), 0)
    r["n_medidas"] = str(sum(len(ev.get(k, [])) for k in ("latencias_53a", "latencias_grande", "sin_precarga")))
    r["K1_grande"] = coma(K[0])
    tr = EVI / "trazas" / "54a-motor-grande-l64.json"
    if tr.exists():
        dd = json.loads(tr.read_text())["datos"]
        pet = [(k, dd["mem_dir"][k]) for k in range(len(dd["mem_pide"])) if dd["mem_pide"][k]
               and (k == 0 or not dd["mem_pide"][k - 1])]
        r["traza_pet"] = " y ".join(coma(v) for _, v in pet[1:3])
    r["L_lim_16"] = str(max(0, 16 - T - 2))
    r["lam_L256"] = coma(MOD.lam(256), 3)
    r["L_oculta"] = str(MOD.pasadas(784) - 7)
    r["lam1_L64"] = coma(MOD.lam(64, 1, T), 3)
    # ancho de banda
    r["demanda_bc"] = str(P)
    r["demanda_mbs"] = coma(P * F_REF / 1e6, 0) + " MB/s"
    # memoria dentro del chip
    bm = bits_motor()
    r["kbit_act"] = coma(bm["act"] / 1024, 0) + " kbit"
    r["kbit_fifo"] = coma(bm["fifo"] / 1024, 0) + " kbit"
    r["kbit_sesgos"] = coma(bm["sesgos"] / 1024, 0) + " kbit"
    r["kbit_desc"] = coma(bm["desc"] / 1024, 0) + " kbit"
    r["kbit_motor"] = coma(sum(bm.values()) / 1024, 0) + " kbit"
    bl = bloques_motor()
    r["ebr_act"], r["ebr_fifo"], r["ebr_sesgos"] = str(bl["act"]), str(bl["fifo"]), str(bl["sesgos"])
    r["ebr_motor"] = str(sum(bl.values()))
    r["ebr_53a_w"] = str(bloques(64, MOD.palabras(DIMS["53a"])))
    r["ebr_grande_w"] = str(bloques(64, MOD.palabras(DIMS["grande"])))
    # máximo de la red que cabe con el motor
    r["n_max"] = coma(MOD.ZONA * P)
    r["capas_max"] = str(1 << MOD.AD)
    r["pas_max"] = str(1 << MOD.AB)
    r["fifo_L100_T16"] = str(fifo_necesaria(100, 1, 16))
    r["fifo_L100_T32"] = str(fifo_necesaria(100, 1, 32))
    # síntesis
    es = evidencia("54a-motor-red").get("sintesis", {})
    for fam in ("ice40", "ecp5", "gowin", "xilinx", "intel"):
        s = es.get(fam, {})
        for rec in ("lut", "ff", "bram", "dsp"):
            v = s.get("recursos", {}).get(rec)
            r[f"{rec}_{fam}"] = coma(v) if v is not None else PENDIENTE
        if s.get("fmax_mhz"):
            f = s["fmax_mhz"]
            r[f"fmax_{fam}"] = coma(f, 0) + " MHz"
            r[f"lat52_{fam}"] = coma(MOD.ciclos_calculo(DIMS["53a"]) / f, 1) + " µs"
            r[f"latg_{fam}"] = coma(MOD.ciclos_calculo(DIMS["grande"]) / f, 0) + " µs"
        else:
            r[f"fmax_{fam}"] = r[f"lat52_{fam}"] = r[f"latg_{fam}"] = PENDIENTE
    s = es.get("ice40", {})
    if s.get("fmax_mhz"):
        r["cabe_ice40"] = (f"cabe, con {s['recursos']['dsp']} de los 8 DSP y {s['recursos']['bram']} de los 30 EBR, "
                           f"a {coma(s['fmax_mhz'], 0)} MHz según nextpnr")
    elif s:
        d = s.get("recursos", {}).get("dsp")
        r["cabe_ice40"] = "no cabe" + (f": la síntesis pide {d} DSP y el chip tiene 8" if d is not None else "")
    else:
        r["cabe_ice40"] = PENDIENTE
    e52 = evidencia("53a-mlp-mnist").get("sintesis", {})
    for fam in ("ecp5", "gowin"):
        s = e52.get(fam, {}).get("recursos", {})
        r[f"lut52_{fam}"] = coma(s["lut"]) if "lut" in s else PENDIENTE
        r[f"bram52_{fam}"] = coma(s["bram"]) if "bram" in s else PENDIENTE
    # ejercicios
    d4 = [(784, 128), (128, 64), (64, 10)]
    r["ej4_K"] = coma(MOD.palabras(d4))
    r["ej4_C"] = coma(MOD.ciclos_calculo(d4))
    r["ej4_efic"] = pct(eficiencia(d4))
    r["ej4_pesos"] = coma(pesos(d4))
    r["ej4_us"] = coma(MOD.ciclos_calculo(d4) / F_REF * 1e6, 1) + " µs"
    r["ej12_Dmin"] = str(fifo_necesaria(32, 1, T))
    r["ej12_ahorro"] = coma(int(round(MOD.ciclos_formula(DIMS["53a"], 32, 1, fifo=2 * T))) - MOD.ciclos_calculo(DIMS["53a"]))
    r["ej5_kpre"] = coma(min(64, max(0, 98 - 20 - 7) / 4), 2)
    r["ej5_lam_ventana"] = coma(64 / (20 + 16 * 4 + 2), 3)
    r["ej7_ebr_sesgo1"] = str(bloques(32, (1 << MOD.AB) * P))
    lam5 = MOD.lam(20, 4)
    r["ej5_beta"] = coma(0.25, 2)
    r["ej5_lam"] = coma(lam5, 2)
    r["ej5_C"] = coma(int(round(MOD.ciclos_formula(DIMS["grande"], 20, 4))))
    r["ej5_ms"] = coma(MOD.ciclos_formula(DIMS["grande"], 20, 4) / F_REF * 1e3, 2) + " ms"
    r["ej5_pmax"] = "2"
    for L in (100,):
        for tt in (16, 32):
            dd = fifo_necesaria(L, 1, tt)
            r[f"ej6_D{tt}"] = str(dd)
            r[f"ej6_D{tt}_pot"] = str(1 << math.ceil(math.log2(dd)))
            r[f"ej6_ebr{tt}"] = str(bloques(64, 1 << math.ceil(math.log2(dd))))
    r["ej7_motor"] = r["kbit_motor"]
    r["ej7_cableada"] = r["kbit_grande"]
    r["ej8_R_bits"] = str(math.floor(CHIPS["ecp5"][1] / bits_cableada(DIMS["53a"])))
    r["ej8_R"] = str(56 // bloques(64, MOD.palabras(DIMS["53a"])))
    r["ej3_B4_dem"] = coma(P / 4, 0)
    r["ej12_sin"] = coma(int(round(MOD.ciclos_formula(DIMS["53a"], 32, 1, fifo=T))))
    r["ej12_con"] = coma(int(round(MOD.ciclos_formula(DIMS["53a"], 32, 1, fifo=2 * T))))
    r["ej12_lam_sin"] = coma(MOD.lam(32, 1, T), 3)
    r["ej12_lam_con"] = coma(MOD.lam(32, 1, 2 * T), 3)
    sol = evidencia("54-e10-burbujas").get("simulacion", {})
    r["ej10_pasa"] = "pasa" if sol and all(v["pasan"] and not v["fallan"] for v in sol.values()) else "pendiente"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
