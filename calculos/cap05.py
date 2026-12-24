"""Cifras del capítulo 5 (máquinas de estados, memorias y FIFO): {=cap05.clave}.

Salen de los modelos de hdl/05a-fsm, hdl/05b-fifo-sincrona y hdl/05c-fifo-asincrona, de NumPy y de la evidencia
del banco (evidencia/05*.json). Las funciones las usan también figuras/05_graficas.py y figuras/05_figuras.py.

Uso: python calculos/cap05.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


FSM = _modelo("05a-fsm")
SINC = _modelo("05b-fifo-sincrona")
ASIN = _modelo("05c-fifo-asincrona")


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


# ---------------------------------------------------------------- Gray y binario
def gray(b):
    return b ^ (b >> 1)


def de_gray(g):
    b = 0
    while g:
        b ^= g
        g >>= 1
    return b


def unos_finales(b):
    t = 0
    while b & 1:
        t, b = t + 1, b >> 1
    return t


def conmutaciones_binario(n):
    """Media de bits que cambian por incremento en un contador binario de n bits (vuelta incluida)."""
    return float(np.mean([bin(b ^ ((b + 1) % (1 << n))).count("1") for b in range(1 << n)]))


def error_muestreo_binario(b, n):
    """Peor error al muestrear b → b+1 a medio cambiar: mezcla de bits viejos y nuevos, frente al más cercano."""
    nuevo = (b + 1) % (1 << n)
    dif = b ^ nuevo
    bits = [i for i in range(n) if dif >> i & 1]
    peor = 0
    for m in range(1 << len(bits)):
        v = b
        for j, i in enumerate(bits):
            if m >> j & 1:
                v ^= 1 << i
        peor = max(peor, min(abs(v - b), abs(v - (b + 1))))
    return peor


def error_muestreo_gray(b, n):
    g0, g1 = gray(b), gray((b + 1) % (1 << n))
    dif = g0 ^ g1
    vals = [de_gray(g0), de_gray(g0 ^ dif)]
    return max(min(abs(v - b), abs(v - (b + 1) % (1 << n))) for v in vals)


# ---------------------------------------------------------------- LUT
def niveles(n, K):
    """Profundidad mínima de un árbol de LUT de K entradas para una función que depende de n entradas."""
    return max(1, math.ceil(math.log(n) / math.log(K) - 1e-12)) if n > 1 else 1


def entradas_siguiente(S, codif, arcos=2, x=1):
    """Entradas de la función de estado siguiente de un bit: binario ⌈log2 S⌉ + x; one-hot: predecesores + x."""
    return (math.ceil(math.log2(S)) if codif == "binario" else arcos) + x


# ---------------------------------------------------------------- colas
def rho(p, q):
    return p * (1 - q) / (q * (1 - p))


def profundidad_prob(p, q, eps):
    return math.log(eps) / math.log(rho(p, q))


@lru_cache(maxsize=None)
def ocupacion_aleatoria(p, q, ciclos=400_000):
    return SINC.ocupaciones_aleatorias(p, q, ciclos, AW=10, semilla=5)


def cola_teorica(p, q, kmax):
    """Distribución estacionaria de la cadena de nacimiento y muerte: π₀ p = π₁ q(1−p), π_{k+1} = ρ π_k."""
    r = rho(p, q)
    pi = np.empty(kmax + 1)
    pi[0] = 1.0
    pi[1] = p / (q * (1 - p))
    for k in range(2, kmax + 1):
        pi[k] = pi[k - 1] * r
    return pi / pi.sum()


# ---------------------------------------------------------------- FIFO asíncrona (modelo)
@lru_cache(maxsize=None)
def caudal(AW, tr, t_fin=5000.0):
    return ASIN.caudal(AW, 1.0, tr, t_fin=t_fin)[0]


def rafaga(B, ratio, AW=7, pausa=None, t_fin=None):
    """Ocupación máxima con ráfagas de B palabras a f_w y lector continuo a f_r = ratio·f_w."""
    pausa = pausa if pausa is not None else int(3 * B)
    t_fin = t_fin or 6 * (B + pausa)
    return ASIN.caudal(AW, 1.0, 1 / ratio, rafaga=B, pausa=pausa, t_fin=t_fin)


def latencia_vacia(tr=1.3, fase=0.37):
    """Ciclos de rclk desde la escritura de la primera palabra hasta que vacia baja, en el modelo."""
    f = ASIN.FifoAsincrona(4)
    escrita = None
    for t, d in ASIN.flancos(1.0, tr, fase, 100.0):
        if d == "w":
            if f.flanco_w(escrita is None, 7) and escrita is None:
                escrita = t
        else:
            f.flanco_r(False)
            if escrita is not None and not f.vacia:
                return (t - escrita) / tr
    return None


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    r = {}
    # codificación de estados
    for S in (5, 32):
        r[f"bits_bin_{S}"] = str(math.ceil(math.log2(S)))
        r[f"bits_oh_{S}"] = str(S)
    r["ent_bin_32"] = str(entradas_siguiente(32, "binario"))
    r["niv_bin_32_k4"] = str(niveles(entradas_siguiente(32, "binario"), 4))
    r["niv_bin_32_k6"] = str(niveles(entradas_siguiente(32, "binario"), 6))
    # Gray
    r["conm_4"] = coma(conmutaciones_binario(4), 3)
    r["conm_10"] = coma(conmutaciones_binario(10), 3)
    r["err_bin_5"] = str(max(error_muestreo_binario(b, 5) for b in range(31)))
    r["err_bin_15"] = str(error_muestreo_binario(15, 5))
    r["err_bin_7"] = str(error_muestreo_binario(7, 5))
    r["err_gray_5"] = str(max(error_muestreo_gray(b, 5) for b in range(32)))
    r["g_lleno_ej"] = f"{gray(1):03b} y {gray(5):03b}"
    # cola aleatoria
    p, q = 0.45, 0.5
    r["rho"] = coma(rho(p, q), 3)
    r["d_6"] = coma(profundidad_prob(p, q, 1e-6), 1)
    r["d_9"] = coma(profundidad_prob(p, q, 1e-9), 1)
    r["d_6_ent"] = str(2 ** math.ceil(math.log2(profundidad_prob(p, q, 1e-6))))
    oc = ocupacion_aleatoria(p, q)
    r["oc_media_med"] = coma(float(oc.mean()), 2)
    pi = cola_teorica(p, q, 400)
    r["oc_media_teo"] = coma(float((np.arange(401) * pi).sum()), 2)
    r["oc_max_med"] = str(int(oc.max()))
    p2, q2 = 0.49, 0.5
    r["rho_049"] = coma(rho(p2, q2), 3)
    r["d_6_049"] = coma(profundidad_prob(p2, q2, 1e-6), 0)
    # ráfagas
    B, ratio = 64, 0.6
    eta, nmax, _ = rafaga(B, ratio)
    r["raf_B"], r["raf_ratio"] = str(B), coma(ratio, 1)
    r["raf_teo_sin"] = coma(B * (1 - ratio), 1)
    r["raf_med"] = str(nmax)
    lat = latencia_vacia(1 / ratio)
    r["lat_vacia"] = coma(lat, 2)
    r["raf_teo"] = coma(B * (1 - ratio) + lat + 1, 1)
    r["lat_lee"] = coma(lat + 1, 2)
    # caudal frente a profundidad (relojes iguales)
    for AW in (2, 3, 4):
        r[f"caudal_d{1 << AW}"] = coma(caudal(AW, 1.0), 3)
    r["lazo_ciclos"] = coma(4 / caudal(2, 1.0), 2)
    r["caudal_d4_13"] = coma(caudal(2, 1.3), 3)
    r["caudal_d8_13"] = coma(caudal(3, 1.3), 3)
    r["lim_13"] = coma(1 / 1.3, 3)
    r["ratio_049"] = coma(profundidad_prob(p2, q2, 1e-6) / profundidad_prob(p, q, 1e-6), 1)
    # ejercicios
    r["ej1_xor"] = "9"
    r["ej1_niv"] = str(niveles(10, 4))
    r["ej2_bin"] = coma(2 * (1 - 2 ** -16) * 1e8 / 1e6, 3) + " millones"
    r["ej2_gray"] = coma(1e8 / 1e6, 0) + " millones"
    r["ej3_g5"], r["ej3_g13"] = f"{gray(5):04b}", f"{gray(13):04b}"
    for pat in ("1101", "1111"):
        d = FSM.transiciones(pat)
        k = len(pat)
        iguales = [s_ for s_ in range(k) if d[s_] == d[k]]
        r[f"ej5_{pat}_moore"] = str(k + 1)
        r[f"ej5_{pat}_igual"] = pat[:iguales[0]] if iguales and iguales[0] else "—"
    fe, fl, Bl, tau = 25.0, 21.0, 640, 4
    r["ej6_media_e"] = coma(fe * Bl / (Bl + 160), 1) + " MHz"
    r["ej6_n"] = coma(Bl * (1 - fl / fe) + tau, 1)
    r["ej6_d"] = str(2 ** math.ceil(math.log2(Bl * (1 - fl / fe) + tau)))
    r["ej7_c"] = coma(4 / 70e-9 / 1e6, 1) + " millones de palabras por segundo"
    r["ej7_c3"] = coma(4 / 90e-9 / 1e6, 1) + " millones"
    r["ej8_rho"] = coma(rho(0.3, 0.4), 4)
    r["ej8_d6"] = coma(profundidad_prob(0.3, 0.4, 1e-6), 1)
    r["ej8_d12"] = coma(profundidad_prob(0.3, 0.4, 1e-12), 1)
    r["ej8_rho2"] = coma(rho(0.3, 0.32), 4)
    r["ej8_d6_2"] = coma(profundidad_prob(0.3, 0.32, 1e-6), 1)
    c = p / (q * (1 - p))
    r["ej4_c"] = coma(c, 3)
    r["ej4_media"] = coma(c / ((1 - rho(p, q)) * (1 - rho(p, q) + c)), 2)
    # síntesis
    for d, nom in (("05a-fsm", "a"), ("05d-fsm-binaria", "d"), ("05b-fifo-sincrona", "b"),
                   ("05c-fifo-asincrona", "c")):
        try:
            ev = evidencia(d).get("sintesis", {})
        except FileNotFoundError:
            continue
        for fam, s in ev.items():
            if s.get("fmax_mhz") and fam != "kria":
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            for rec, v in s.get("recursos", {}).items():
                r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        k = ev.get("kria", {})
        if "wns_ns" in k:
            r[f"wns_{nom}_kria"] = coma(k["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k["objetivo_mhz"]) + " MHz"
            r[f"cumple_{nom}_kria"] = "cumple" if k["cumple"] else "no cumple"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
