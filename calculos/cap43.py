"""Cifras del capítulo 43 (NCO, DDS y CORDIC): {=cap43.clave}.

Todo sale de aquí: de los modelos de hdl/43a-nco, hdl/43b-cordic y hdl/43c-nco-dither, de la evidencia del banco
(evidencia/*.json y los informes de camino crítico de nextpnr guardados en evidencia/caminos/) o de NumPy.
Las funciones de este módulo las usan también figuras/43_graficas.py y figuras/43_figuras.py.

Uso: python calculos/cap43.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import re
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True   # importar los modelos no debe dejar __pycache__ en hdl/

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


NCO = _modelo("43a-nco")
CORDIC = _modelo("43b-cordic")
DITHER = _modelo("43c-nco-dither")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def db(v, dec=2):
    return coma(v, dec) + " dB"


# ---------------------------------------------------------------- NCO vectorizado (igual que los modelos)
def nco_vec(fcw, n, N=32, P=12, A=16, dither=None):
    """(seno, coseno) enteros, como modelo.nco() de 43a; dither: array de n enteros que se suman antes de truncar."""
    fase = (np.arange(1, n + 1, dtype=np.int64) * np.int64(fcw)) % (1 << N) if N < 40 else None
    if dither is not None:
        fase = (fase + dither) % (1 << N)
    ps = fase >> (N - P)
    t = NCO.tabla_cuarto(P, A)
    m = P - 2

    def una(p):
        cuad, idx = p >> m, p & ((1 << m) - 1)
        idx = np.where(cuad & 1, (1 << m) - 1 - idx, idx)
        v = t[idx]
        return np.where(cuad & 2, -v, v)
    return una(ps), una((ps + (1 << m)) % (1 << P))


def espectro(s, c, A=16):
    """Espectro de la señal compleja c + j·s, en dBc respecto de la portadora; devuelve (dBc, k0)."""
    x = (c + 1j * s) / ((1 << (A - 1)) - 1)
    X = np.abs(np.fft.fft(x)) / len(x)
    k0 = int(np.argmax(X))
    d = 20 * np.log10(X / X[k0] + 1e-30)
    return d, k0


def peor_espurio(d, k0):
    e = d.copy()
    e[k0] = -400
    k = int(np.argmax(e))
    return float(e[k]), k


def snr_medida(s, c, A=16):
    """Potencia de la portadora frente a todo lo demás (ruido y espurios), en dB."""
    x = (c + 1j * s) / ((1 << (A - 1)) - 1)
    X = np.abs(np.fft.fft(x)) ** 2
    k0 = int(np.argmax(X))
    return 10 * np.log10(X[k0] / (X.sum() - X[k0]))


def periodo_error(fcw, N=32, P=12):
    """L = 2^B / mcd(FCW mod 2^B, 2^B), B = N − P (L = 1: error constante)."""
    B = N - P
    r = fcw % (1 << B)
    return (1 << B) // math.gcd(r, 1 << B) if r else 1


def factor_espurio(L):
    """(π/L)/sen(π/L): lo que el peor espurio supera a 2^-P."""
    return (math.pi / L) / math.sin(math.pi / L)


def espurio_teorico(P, L):
    return -6.0206 * P + 20 * math.log10(factor_espurio(L))


def fcw_con_L(P, L, K=16, N=32, m=3893):
    """FCW = m'·2^(N−K) (secuencia de periodo ≤ 2^K, FFT coherente) cuyo error de truncación tiene periodo L."""
    b = K - P                         # bits descartados, en unidades de 2^(N−K)
    if L >= (1 << b):
        mm = m | 1                    # impar: L = 2^b
    else:
        paso = (1 << b) // L          # mm ≡ paso·(impar) mod 2^b
        mm = (m // (1 << b)) * (1 << b) + paso * 1
    return mm << (N - K)


# ---------------------------------------------------------------- CORDIC
def cordic_error(w=16, iter_=16, g=4, paso=16):
    """Error máximo de seno y coseno (en LSB de salida) frente a la amplitud ideal 2^(w-1) − 1."""
    a = (1 << (w - 1)) - 1
    e = 0.0
    for k in range(0, 1 << w, max(1, paso)):
        s, c = CORDIC.seno_coseno(k, w, iter_, g)
        th = 2 * math.pi * k / (1 << w)
        e = max(e, abs(s - a * math.sin(th)), abs(c - a * math.cos(th)))
    return e


def cordic_error_sin_guarda(iter_=16, w=16, paso=16):
    """G = 0: un diseño ingenuo que trunca sin bits de guarda (el modelo de 43b exige G ≥ 1)."""
    a = (1 << (w - 1)) - 1
    x0 = round(a / CORDIC.ganancia(iter_))
    m = 1 << w
    e = 0.0
    for k in range(0, m, paso):
        x, y, z = x0, 0, k
        if ((z >> (w - 1)) ^ (z >> (w - 2))) & 1:
            x, y, z = -x, -y, z ^ (1 << (w - 1))
        z = z - m if z >> (w - 1) else z
        for i in range(iter_):
            at = CORDIC.atan_w(i, w)
            if z >= 0:
                x, y, z = x - (y >> i), y + (x >> i), z - at
            else:
                x, y, z = x + (y >> i), y - (x >> i), z + at
        th = 2 * math.pi * k / m
        e = max(e, abs(y - a * math.sin(th)), abs(x - a * math.cos(th)))
    return e


def residuo_max(n, angulos=2001):
    """Máximo de |z_n| (rad) con aritmética exacta, para ángulos uniformes en [−π/2, π/2]."""
    z = np.linspace(-math.pi / 2, math.pi / 2, angulos)
    for i in range(n):
        z = z - np.where(z >= 0, 1, -1) * math.atan(2.0 ** -i)
    return float(np.max(np.abs(z)))


def taylor_error(grado):
    """Error máximo de sen x con su polinomio de Taylor de grado impar en [0, π/4], y su cota |x|^(g+2)/(g+2)!."""
    x = np.linspace(0, math.pi / 4, 20001)
    p = np.zeros_like(x)
    for k in range(1, grado + 1, 2):
        p += (-1) ** ((k - 1) // 2) * x ** k / math.factorial(k)
    return float(np.max(np.abs(np.sin(x) - p))), (math.pi / 4) ** (grado + 2) / math.factorial(grado + 2)


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def camino(familia):
    """Del informe de nextpnr de 43a: retardo del primer elemento (clk-to-q), total, lógica y rutado."""
    t = (REPO / "evidencia" / "caminos" / f"43a-nco-{familia}.txt").read_text(encoding="utf-8")
    cq = re.search(r"clk-to-q\s+([\d.]+)\s+[\d.]+\s+Source\s+(\S+)", t)
    tot = re.search(r"([\d.]+) ns logic, ([\d.]+) ns routing", t)
    acarreos = len(re.findall(r"COUT|FCO", t))
    return {"cq": float(cq.group(1)), "origen": cq.group(2), "logica": float(tot.group(1)),
            "rutado": float(tot.group(2)), "acarreos": acarreos}


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # acumulador de fase
    for fclk, nom in ((100e6, "100"), (27e6, "27"), (25e6, "25")):
        r[f"res_{nom}"] = coma(fclk / 2 ** 32 * 1000, 2) + " mHz"
    fcw = round(1e6 * 2 ** 32 / 100e6)
    r["fcw_1mhz"] = coma(fcw)
    r["fcw_1mhz_hex"] = f"0x{fcw:08X}"
    r["f_1mhz"] = coma(fcw * 100e6 / 2 ** 32, 4) + " Hz"
    r["err_1mhz"] = coma((fcw * 100e6 / 2 ** 32 - 1e6) * 1000, 1) + " mHz"
    fcw = round(440 * 2 ** 32 / 27e6)
    r["fcw_440"] = coma(fcw)
    r["f_440"] = coma(fcw * 27e6 / 2 ** 32, 4) + " Hz"
    r["err_440"] = coma((fcw * 27e6 / 2 ** 32 - 440) * 1000, 2) + " mHz"
    fcw = round(1e6 * 2 ** 32 / 27e6)
    r["fcw_1mhz_27"] = coma(fcw)
    r["f_1mhz_27"] = coma(fcw * 27e6 / 2 ** 32, 3) + " Hz"
    r["nyquist_27"] = coma(27e6 / 2 / 1e6, 1) + " MHz"
    # truncamiento y espurios del modelo de 43a
    n = 1 << 16
    for etiqueta, L in (("16", 16), ("2", 2), ("4", 4)):
        f = fcw_con_L(12, L)
        assert periodo_error(f) == L, (L, periodo_error(f))
        s, c = nco_vec(f, n)
        if etiqueta == "16":   # el modelo vectorizado es el de 43a, bit a bit
            s2, c2 = NCO.nco(f, 2000)
            assert np.array_equal(s[:2000], s2) and np.array_equal(c[:2000], c2)
        d, k0 = espectro(s, c)
        e, k = peor_espurio(d, k0)
        r[f"fcw_L{etiqueta}"] = f"0x{f:08X}"
        r[f"esp_L{etiqueta}"] = db(e) + "c"
        r[f"esp_teo_L{etiqueta}"] = db(espurio_teorico(12, L)) + "c"
        r[f"sfdr_L{etiqueta}"] = db(-e)
        r[f"k0_L{etiqueta}"] = str(k0)
        r[f"kesp_L{etiqueta}"] = coma(k if k < n // 2 else k - n)
        r[f"fe_L{etiqueta}"] = coma((f % (1 << 20)) / (1 << 20), 4)
    r["factor_L2"] = db(20 * math.log10(factor_espurio(2)))
    r["factor_L4"] = db(20 * math.log10(factor_espurio(4)))
    r["factor_L16"] = db(20 * math.log10(factor_espurio(16)), 3)
    r["sfdr_p12"] = db(6.0206 * 12)
    r["sfdr_p12_peor"] = db(6.0206 * 12 - 20 * math.log10(factor_espurio(2)))
    r["delta_p12"] = coma(2 * math.pi / 2 ** 12 * 1000, 3) + " mrad"
    # amplitud y SNR
    r["snr_a16"] = db(6.0206 * 16 + 1.7609)
    r["snr_a8"] = db(6.0206 * 8 + 1.7609)
    r["sfdr_p6"] = db(6.0206 * 6, 0)
    r["fcw_1khz_25"] = coma(round(1e3 * 2 ** 32 / 25e6))
    r["snr_p12"] = db(6.0206 * 12 + 10 * math.log10(3 / math.pi ** 2))
    r["c_fase"] = coma(10 * math.log10(3 / math.pi ** 2), 2)
    r["c_dither"] = coma(10 * math.log10(1.5 / math.pi ** 2), 2)
    tot = 1 / (1 / 10 ** ((6.0206 * 16 + 1.7609) / 10) + 1 / 10 ** ((6.0206 * 12 + 10 * math.log10(3 / math.pi ** 2)) / 10))
    r["snr_total_teo"] = db(10 * math.log10(tot))
    s, c = nco_vec(fcw_con_L(12, 16), n)
    r["snr_total_med"] = db(snr_medida(s, c))
    # memoria
    r["bits_entera"] = coma(2 ** 12 * 16)
    r["bits_cuarto"] = coma(2 ** 10 * 15)
    r["ahorro"] = coma(2 ** 12 * 16 / (2 ** 10 * 15), 2)
    r["bits_p14_entera"] = coma(2 ** 14 * 18)
    r["bits_p14_cuarto"] = coma(2 ** 12 * 17)
    # dither (modelo de 43c)
    f = fcw_con_L(12, 16)
    for clave, con in (("sin", False), ("con", True)):
        s, c = DITHER.nco(f, n, dither=con)
        d, k0 = espectro(s, c)
        e, _ = peor_espurio(d, k0)
        r[f"dither_{clave}_esp"] = db(e) + "c"
        r[f"dither_{clave}_snr"] = db(snr_medida(s, c))
        r[f"dither_{clave}_suelo"] = db(float(np.median(d))) + "c"
    r["snr_p12_dither"] = db(6.0206 * 12 + 10 * math.log10(1.5 / math.pi ** 2))
    # CORDIC
    k = 1 / CORDIC.ganancia(64)
    r["k_inf"] = coma(k, 6)
    r["g_inf"] = coma(1 / k, 6)
    r["k_16"] = coma(1 / CORDIC.ganancia(16), 6)
    r["k_4"] = coma(1 / CORDIC.ganancia(4), 6)
    r["k_dif_16"] = coma((1 / CORDIC.ganancia(16) - k) * 1e10, 2) + " · 10⁻¹⁰"
    rango = sum(math.atan(2.0 ** -i) for i in range(64))
    r["rango_rad"] = coma(rango, 4) + " rad"
    r["rango_num"] = coma(rango, 4)
    r["rango_grados"] = coma(math.degrees(rango), 2) + "°"
    r["cota_16"] = coma(math.atan(2.0 ** -15) * 1e6, 1) + " µrad"
    r["cota_16_lsb"] = coma(math.atan(2.0 ** -15) * ((1 << 15) - 1), 2)
    r["residuo_10"] = coma(residuo_max(10) * 1e3, 3) + " mrad"
    r["cota_10"] = coma(math.atan(2.0 ** -9) * 1e3, 3) + " mrad"
    r["x0_k"] = coma(CORDIC.entrada_k())
    r["latencia_cordic"] = str(CORDIC.latencia())
    r["err_g0"] = coma(cordic_error_sin_guarda(16), 2) + " LSB"
    for g in (2, 4):
        r[f"err_g{g}"] = coma(cordic_error(16, 16, g), 2) + " LSB"
    r["err_def"] = r["err_g4"]
    r["bits_def"] = coma(15 - math.log2(cordic_error(16, 16, 4)), 1)
    r["err_8"] = coma(cordic_error(16, 8, 4), 1) + " LSB"
    r["atan_15_w20"] = str(CORDIC.atan_w(15, 20))
    r["atan_0_w20"] = coma(CORDIC.atan_w(0, 20))
    # Taylor
    for gr in (5, 7):
        e, cota = taylor_error(gr)
        r[f"taylor{gr}_err"] = coma(e * 1e6, 2) + " · 10⁻⁶"
        r[f"taylor{gr}_cota"] = coma(cota * 1e6, 2) + " · 10⁻⁶"
        r[f"taylor{gr}_bits"] = coma(-math.log2(e), 1)
    # tres primeras microrrotaciones con z0 = 1 rad, y la vectorización de (0,3; 0,8)
    z = 1.0
    for i in range(3):
        r[f"alfa{i}_grados"] = coma(math.degrees(math.atan(2.0 ** -i)), 1) + "°"
        r[f"alfa{i}_rad"] = coma(math.atan(2.0 ** -i), 3)
        z -= (1 if z >= 0 else -1) * math.atan(2.0 ** -i)
        r[f"z{i + 1}"] = coma(z, 3)
    r["vec_grados"] = coma(math.degrees(math.atan2(0.8, 0.3)), 1) + "°"
    # ejercicios
    L, P = 16, 12
    r["ej2_k1"] = db(20 * math.log10(2 ** -P * math.pi / (L * math.sin(math.pi / L)))) + "c"
    r["ej2_k2"] = db(20 * math.log10(2 ** -P * math.pi / (L * math.sin(2 * math.pi / L)))) + "c"
    r["ej2_k2_rel"] = db(20 * math.log10(math.sin(math.pi / L) / math.sin(2 * math.pi / L)))
    r["ej4_cota_g"] = coma(math.exp(sum(4.0 ** -i for i in range(64)) / 2), 4)
    r["ej4_suma"] = coma(sum(4.0 ** -i for i in range(64)), 4)
    r["ej7_sfdr"] = db(6.0206 * 14)
    r["ej7_snr"] = db(6.0206 * 18 + 1.7609)
    r["ej7_dif"] = db(6.0206 * 18 + 1.7609 - 6.0206 * 14, 1)
    a = (1 << 15) - 1
    r["ej8_n"] = str(next(n for n in range(1, 40) if a * math.atan(2.0 ** -(n - 1)) <= 1))
    r["ej8_lsb_15"] = coma(a * math.atan(2.0 ** -14), 2)
    r["ej8_lsb_16"] = coma(a * math.atan(2.0 ** -15), 2)
    r["ej1_ps"] = "4095"
    r["delta_p12_grados"] = coma(360 / 2 ** 12, 4) + "°"
    # síntesis: evidencia del banco y caminos críticos
    for d, nom in (("43a-nco", "a"), ("43b-cordic", "b"), ("43c-nco-dither", "c")):
        ev = evidencia(d)["sintesis"]
        for fam in ("ice40", "ecp5", "gowin", "kria"):
            if ev.get(fam, {}).get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(ev[fam]["fmax_mhz"], 0) + " MHz"
        for fam, s in ev.items():
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
    for d, nom in (("43a-nco", "a"), ("43b-cordic", "b"), ("43c-nco-dither", "c")):
        k26 = evidencia(d)["sintesis"].get("kria", {})
        if "wns_ns" in k26:
            r[f"wns_{nom}_kria"] = coma(k26["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k26["objetivo_mhz"]) + " MHz"
    ev = evidencia("43a-nco")["sintesis"]
    eb = evidencia("43b-cordic")["sintesis"]
    r["ratio_b_ice40"] = coma(eb["ice40"]["recursos"]["lut"] / eb["ecp5"]["recursos"]["lut"], 1)
    r["ff_dif_kria"] = coma(ev["ecp5"]["recursos"]["ff"] - ev["kria"]["recursos"]["ff"])
    for fam in ("ice40", "ecp5", "gowin"):
        c = camino(fam)
        r[f"cq_{fam}"] = coma(c["cq"], 2) + " ns"
        r[f"logica_{fam}"] = coma(c["logica"], 2) + " ns"
        r[f"rutado_{fam}"] = coma(c["rutado"], 2) + " ns"
        r[f"total_{fam}"] = coma(c["logica"] + c["rutado"], 2) + " ns"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
