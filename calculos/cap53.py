"""Cifras del capítulo 53 (Una red densa en RTL): {=cap53.clave}.

Salen de hdl/53a-mlp-mnist (resultados.json y red_float.npz, que escribe entrena.py; los pesos
enteros de rtl/*.hex por su modelo), de MNIST (datos/), de la evidencia del banco
(evidencia/53a-mlp-mnist.json, evidencia/53-precision.json que escribe la prueba
mnist_completo y la traza evidencia/trazas/53a-mlp-imagen.json) y de NumPy.
Las funciones de este módulo las usan también figuras/53_graficas.py y 53_figuras.py.

Uso: python calculos/cap53.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
DIS = REPO / "hdl" / "53a-mlp-mnist"
EVI = REPO / "evidencia"


def _mod(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MNIST = _mod("mnist_53a", DIS / "mnist.py")
MODELO = _mod("modelo_53a", DIS / "modelo.py")
RES = json.loads((DIS / "resultados.json").read_text())
N0, N1, N2, P = MODELO.N0, MODELO.N1, MODELO.N2, MODELO.P
PROFUNDIDAD = 4           # etapas entre emitir un término y tener la pasada acumulada (lectura, operandos, producto, suma)


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def cientifica(v, dec=1):
    """2,5·10⁻¹² con exponente en superíndices."""
    e = int(np.floor(np.log10(abs(v))))
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    return coma(v / 10 ** e, dec) + "·10" + str(e).translate(sup)


def pct(v, dec=2):
    return coma(100 * v, dec) + " %"


# ---------------------------------------------------------------- datos y red
def red_float():
    d = np.load(DIS / "red_float.npz")
    return d["W1"], d["b1"], d["W2"], d["b2"]


def prueba():
    return MNIST.cargar("test")


def adelante(X, W1, b1, W2, b2):
    z1 = X @ W1.T + b1
    h = np.maximum(z1, 0)
    return z1, h, h @ W2.T + b2


def perdida(z, y):
    z = z - z.max(1, keepdims=True)
    return float(np.mean(np.log(np.exp(z).sum(1)) - z[np.arange(len(y)), y]))


def cuant_pesos(W, b):
    m = (1 << (b - 1)) - 1
    s = np.max(np.abs(W)) / m
    return np.clip(np.round(W / s), -m, m) * s, s


def perdida_pesos_cuant(bits, sorteos=20):
    """Pérdida de prueba de la red real con los pesos redondeados a b bits (sin reentrenar), y la media
    con un error uniforme de ±s_w/2 en cada peso (sorteos con semilla 48), que anula el término lineal."""
    X, y = prueba()
    X = X / 255.0
    W1, b1, W2, b2 = red_float()
    rng = np.random.default_rng(48)
    red_, azar = [], []
    for b in bits:
        V1, s1 = cuant_pesos(W1, b)
        V2, s2 = cuant_pesos(W2, b)
        red_.append(perdida(adelante(X, V1, b1, V2, b2)[2], y))
        L = [perdida(adelante(X, W1 + s1 * rng.uniform(-0.5, 0.5, W1.shape), b1,
                              W2 + s2 * rng.uniform(-0.5, 0.5, W2.shape), b2)[2], y) for _ in range(sorteos)]
        azar.append(float(np.mean(L)))
    return perdida(adelante(X, W1, b1, W2, b2)[2], y), red_, azar


# ---------------------------------------------------------------- plegado y memoria
def ciclos(p, capas=((N0, N1), (N1, N2)), d=PROFUNDIDAD, carga=N0 // 8, salidas=N2):
    """Ciclos por imagen del diseño plegado con p MAC: carga + Σ(⌈M/p⌉·N + d) + argmax."""
    return carga + sum(-(-m // p) * n + d for n, m in capas) + salidas


def eficiencia(p, capas=((N0, N1), (N1, N2))):
    """Fracción de los MAC útiles: Σ N·M / (p · Σ ⌈M/p⌉·N)."""
    return sum(n * m for n, m in capas) / (p * sum(-(-m // p) * n for n, m in capas))


# configuraciones de un bloque EBR de 18 kbit de la ECP5 (ancho, profundidad)
EBR_ECP5 = [(1, 16384), (2, 8192), (4, 4096), (9, 2048), (18, 1024), (36, 512)]


def bloques(ancho, prof, conf=EBR_ECP5):
    """Mínimo de bloques para una memoria de prof palabras de ancho bits: Σ por columnas de una configuración."""
    return min(-(-ancho // w) * -(-prof // d) for w, d in conf)


def bloques_cotas(ancho, prof, capacidad=18432, wmax=36):
    return -(-ancho * prof // capacidad), -(-ancho // wmax)


def evidencia(nombre):
    f = EVI / f"{nombre}.json"
    return json.loads(f.read_text()) if f.exists() else {}


# ---------------------------------------------------------------- todo
def cifras():
    r = {}
    X, y = prueba()
    W1q, b1q, S1, W2q, b2q = MODELO.cargar_pesos()
    clase, punt, z, h = MODELO.red(X, W1q, b1q, S1, W2q, b2q)
    W1, b1, W2, b2 = red_float()
    Xf = X / 255.0
    z1f, hf, z2f = adelante(Xf, W1, b1, W2, b2)
    r["n_prueba"] = coma(len(y))
    r["n_entrena"] = coma(RES["n_entrena"])
    r["epocas"] = str(RES["epocas"])
    r["lote"] = str(RES["lote"])
    r["eta"] = coma(RES["eta"], 2)
    r["momento"] = coma(RES["momento"], 1)
    r["seg_entrena"] = coma(RES["segundos_entrena"], 0) + " s"
    r["seg_epoca"] = coma(np.mean([c["segundos"] for c in RES["curva"]]), 2) + " s"
    r["perdida_final"] = coma(RES["curva"][-1]["perdida"], 3)
    r["prec_float"] = pct(RES["prec_float"])
    r["prec_float_entrena"] = pct(RES["prec_float_entrena"])
    r["prec_ptq8"] = pct(float(np.mean(clase == y)))
    r["coinciden_float"] = pct(RES["hw"]["coinciden_float"])
    r["discrepan_float"] = coma(int(round((1 - RES["hw"]["coinciden_float"]) * len(y))))
    for b in (8, 6, 5, 4, 3, 2):
        r[f"ptq{b}"] = pct(RES["ptq"][str(b)])
        r[f"qat{b}"] = pct(RES["qat"][str(b)])
    r["gana_qat4"] = coma(100 * (RES["qat"]["4"] - RES["ptq"]["4"]), 2) + " puntos"
    r["gana_qat3"] = coma(100 * (RES["qat"]["3"] - RES["ptq"]["3"]), 1) + " puntos"
    r["epocas_qat"] = str(RES["epocas_qat"])
    # comprobación del gradiente
    g = np.array([[a, n] for _, a, n in RES["gradiente"]])
    r["grad_n"] = str(len(g))
    r["grad_err_abs"] = cientifica(float(np.max(np.abs(g[:, 0] - g[:, 1]))))
    r["grad_tipico"] = cientifica(float(np.median(np.abs(g[:, 0]))))
    # activaciones
    r["frac_cero"] = pct(float(np.mean(z1f <= 0)), 0)
    r["h_cero_hw"] = pct(float(np.mean(h == 0)), 0)
    r["h_max"] = str(int(h.max()))
    r["h_bits"] = str(int(h.max()).bit_length())
    r["S1"] = str(S1)
    r["s_w1"] = coma(RES["hw"]["s_w1"], 5)
    r["s_w2"] = coma(RES["hw"]["s_w2"], 5)
    r["s_h"] = coma(RES["hw"]["s_w1"] / 255 * 2 ** S1, 4)
    r["redondeo"] = coma(1 << (S1 - 1))
    a1 = X.astype(np.int64) @ W1q.T + b1q
    r["a1_max"] = coma(int(np.abs(a1).max()))
    r["a1_bits"] = str(int(np.abs(a1).max()).bit_length() + 1)
    cota = 255 * 128 * N0 + int(np.abs(b1q).max())
    r["cota_acc"] = coma(cota)
    r["cota_bits"] = str(cota.bit_length() + 1)
    r["z_max"] = coma(int(np.abs(z).max()))
    # tamaño de la red
    npesos = N0 * N1 + N1 * N2
    r["n_pesos"] = coma(npesos)
    r["n_sesgos"] = str(N1 + N2)
    r["n_mac"] = coma(npesos)
    r["kbit_pesos"] = coma(npesos * 8 / 1024, 1) + " kbit"
    r["kbyte_pesos"] = coma(npesos / 1024, 1) + " KiB"
    r["kbit_float"] = coma(npesos * 32 / 1024, 0) + " kbit"
    # plegado
    r["ciclos_teo"] = coma(ciclos(P))
    r["ciclos_sin_carga"] = coma(ciclos(P) - N0 // 8)
    r["ciclos_p1"] = coma(ciclos(1))
    r["ciclos_p32"] = coma(ciclos(32))
    r["ciclos_p4"] = coma(ciclos(4))
    r["ciclos_p16"] = coma(ciclos(16))
    r["efic_p8"] = pct(eficiencia(8), 1)
    r["efic_p16"] = pct(eficiencia(16), 1)
    r["efic_p32"] = pct(eficiencia(32), 1)
    r["efic_capa2_p8"] = pct(N2 / (8 * -(-N2 // 8)), 1)
    r["d"] = str(PROFUNDIDAD)
    # memoria de pesos
    prof1 = -(-N1 // P) * N0
    r["prof_w1"] = coma(prof1)
    r["ancho_w1"] = str(8 * P)
    r["bloques_w1"] = str(bloques(8 * P, prof1))
    cap, anc = bloques_cotas(8 * P, prof1)
    r["cota_cap_w1"] = str(cap)
    r["cota_anc_w1"] = str(anc)
    r["ebr_ecp5_total"] = "56"
    r["ice40_ebr_kbit"] = "120 kbit"
    r["ice40_spram_kbit"] = "1024 kbit"
    r["ice40_falta"] = coma(npesos * 8 / 1024 / 120, 1)
    # evidencia de la simulación
    ev = evidencia("53-precision")
    if ev:
        r["hw_imagenes"] = coma(ev["imagenes"])
        r["hw_aciertos"] = coma(ev["aciertos"])
        r["hw_prec"] = pct(ev["precision"])
        r["hw_fallos"] = coma(ev["imagenes"] - ev["aciertos"])
        r["ciclos_med"] = coma(ev["ciclos_por_imagen"][0] + N0 // 8)
        r["ciclos_med_sin_carga"] = coma(ev["ciclos_por_imagen"][0])
        conf = np.array(ev["confusion"])
        np.fill_diagonal(conf, 0)
        a, b = np.unravel_index(np.argmax(conf), conf.shape)
        r["conf_peor"] = f"{a} → {b}"
        r["conf_peor_n"] = str(int(conf[a, b]))
    # síntesis
    es = evidencia("53a-mlp-mnist").get("sintesis", {})
    for fam, s in es.items():
        if "recursos" in s:
            for rec, v in s["recursos"].items():
                r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        if s.get("fmax_mhz") and fam != "gowin":
            r[f"fmax_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            r[f"img_s_{fam}"] = coma(int(s["fmax_mhz"] * 1e6 / ciclos(P)))
            r[f"lat_us_{fam}"] = coma(ciclos(P) / s["fmax_mhz"], 1) + " µs"
        if fam == "kria" and "wns_ns" in s:
            r["wns_kria"] = coma(s["wns_ns"], 2) + " ns"
            r["objetivo_kria"] = coma(s["objetivo_mhz"]) + " MHz"
            r["img_s_kria"] = coma(int(s["objetivo_mhz"] * 1e6 / ciclos(P)))
            r["lat_us_kria"] = coma(ciclos(P) / s["objetivo_mhz"], 1) + " µs"
    for fam, tot in (("ecp5", 56), ("gowin", 46)):
        if f"bram_{fam}" in r:
            r[f"bram_pct_{fam}"] = pct(es[fam]["recursos"]["bram"] / tot, 0)
    if "ecp5" in es:
        r["ecp5_27mhz_img_s"] = coma(int(27e6 / ciclos(P)))
    r["img_s_27"] = coma(int(27e6 / ciclos(P)))
    r["lat_ms_27"] = coma(ciclos(P) / 27e3, 3) + " ms"
    r["primeras_etiquetas"] = ", ".join(str(int(v)) for v in y[:10])
    r["uart_ms"] = coma(N0 * 10 / 115200 * 1e3, 0) + " ms"
    r["p_cruce"] = str(math.ceil(36 * N1 * N0 / 18432))
    activa = np.mean(z1f > 0, axis=0)
    muertas = [j for j in range(N1) if activa[j] < 0.01]
    r["muertas"] = ", ".join(str(j) for j in muertas[:-1]) + " y " + str(muertas[-1]) if len(muertas) > 1 \
        else (str(muertas[0]) if muertas else "ninguna")
    r["n_muertas"] = str(len(muertas))
    q2 = [1 - v for v in RES["curvas_qat"]["2"]]
    r["qat2_err_min"] = pct(min(q2), 0)
    r["qat2_err_max"] = pct(max(q2), 0)
    r["efic_red_p32"] = pct(min(eficiencia(k) for k in range(1, 33)), 0)
    w, dd = min(EBR_ECP5, key=lambda c: -(-8 * P // c[0]) * -(-prof1 // c[1]))
    r["bloques_conf"] = f"{-(-8 * P // w)} columnas de {w} bits y {-(-prof1 // dd)} filas de {dd} palabras"
    # ejercicios
    r["ej_ciclos_p4"] = coma(ciclos(4))
    r["ej_bloques_p4"] = str(bloques(32, -(-N1 // 4) * N0))
    r["ej_bloques_p16"] = str(bloques(128, -(-N1 // 16) * N0))
    r["ej_acc_bits"] = str((255 * 128 * N0).bit_length() + 1)
    r["ej2_adelante"] = coma(npesos)
    atras = N0 * N1 + 2 * N1 * N2
    r["ej2_atras"] = coma(atras)
    r["ej2_cociente"] = coma(1 + atras / npesos, 2)
    for b in (8, 10):
        r[f"ej3_dl{b}"] = cientifica(2e-3 * 4.0 ** (6 - b), 2)
    r["ej5_ciclos"] = coma(ciclos(4))
    r["ej5_efic"] = pct(eficiencia(4), 1)
    r["ej5_img_s"] = coma(int(100e6 / ciclos(4)))
    r["ej5_lat"] = coma(ciclos(4) / 100, 2) + " µs"
    for p in (4, 16):
        pr = -(-N1 // p) * N0
        r[f"ej6_b{p}"] = str(bloques(8 * p, pr))
        c1, c2 = bloques_cotas(8 * p, pr)
        r[f"ej6_cap{p}"], r[f"ej6_anc{p}"] = str(c1), str(c2)
        r[f"ej6_prof{p}"] = coma(pr)
    amax = 255 * 127 * N0
    r["ej7_amax"] = coma(amax)
    r["ej7_bits"] = str(amax.bit_length() + 1)
    r["ej7_a255"] = coma(255 * 2 ** S1 - 2 ** (S1 - 1))
    r["ej7_quitar"] = str(amax.bit_length() + 1 - (int(np.abs(a1).max()).bit_length() + 1))
    for S in (S1 - 1, S1, S1 + 1):
        sh = RES["hw"]["s_w1"] / 255 * 2 ** S
        r[f"ej8_sh{S - S1 + 1}"] = coma(sh, 4)
        r[f"ej8_z{S - S1 + 1}"] = coma(255.5 * sh, 1)
    r["ej8_S0"], r["ej8_S2"] = str(S1 - 1), str(S1 + 1)
    r["ej8_libres"] = str(255 - int(h.max()))
    sol = _mod("modelo_48e10", REPO / "soluciones" / "53-e10-mlp-margen" / "modelo.py")
    dud, mal = sol.fallos_dudosos(X, y)
    r["ej10_dudosos"], r["ej10_fallos"] = str(dud), str(mal)
    r["ej10_pct"] = pct(dud / mal, 0)
    for d, nom in (("53-e9-mlp-p4", "e9"), ("53-e10-mlp-margen", "e10")):
        ev_ = evidencia(d).get("sintesis", {}).get("ecp5", {})
        if ev_.get("fmax_mhz"):
            r[f"fmax_{nom}_ecp5"] = coma(ev_["fmax_mhz"], 0) + " MHz"
            r[f"lut_{nom}_ecp5"] = coma(ev_["recursos"]["lut"])
    r["ej12_ebr"] = str(-(-npesos * 8 // 4096))
    r["ej12_ebr_w1"] = str(-(-N0 * N1 * 8 // 4096))
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
