"""Cifras del capítulo 37 (Codificación de canal): {=cap37.clave}.

Salen de los modelos de hdl/37a-hamming, hdl/37b-viterbi y hdl/37c-aleatorizador, de la evidencia del banco
(evidencia/32*.json), de las simulaciones de BER de calculos/cap37_ber.py (evidencia/37-ber.json) o de NumPy y
SciPy. Las figuras importan este módulo.

Uso: python calculos/cap37.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from math import comb
from pathlib import Path

import numpy as np
from scipy.special import erfc

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


HAM = _modelo("37a-hamming")
VIT = _modelo("37b-viterbi")
ALE = _modelo("37c-aleatorizador")

# Mejores códigos de tasa 1/2 por K (generadores en octal; los mismos que Proakis, tabla 8.2-1, y que
# Odenwalder 1970). La distancia libre de cada uno se calcula aquí, no se copia.
MEJORES = {3: (0o5, 0o7), 4: (0o15, 0o17), 5: (0o23, 0o35), 6: (0o53, 0o75), 7: (0o133, 0o171),
           8: (0o247, 0o371), 9: (0o561, 0o753)}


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


def cien(v, dec=1):
    """Notación científica con coma: 1,2·10⁻⁵."""
    if v == 0:
        return "0"
    e = math.floor(math.log10(abs(v)))
    m = v / 10 ** e
    sup = str(e).translate(str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹"))
    return f"{coma(m, dec)}·10{sup}"


# ---------------------------------------------------------------- teoría
def qfun(x):
    return 0.5 * erfc(np.asarray(x, dtype=float) / math.sqrt(2))


def ber_bpsk(ebn0_db):
    return qfun(np.sqrt(2 * 10 ** (np.asarray(ebn0_db) / 10)))


def ebn0_shannon(R):
    """Eb/N0 mínima (lineal) para tasa R bits por dimensión real: (2^(2R) − 1)/(2R)."""
    R = np.asarray(R, dtype=float)
    return (2 ** (2 * R) - 1) / (2 * R)


def hamming_r(k, t):
    """Menor r con 2^r ≥ Σ_{i≤t} C(k + r, i): la cota de Hamming."""
    r = 0
    while 2 ** r < sum(comb(k + r, i) for i in range(t + 1)):
        r += 1
    return r


def p_bloque(n, t, p):
    """Probabilidad de que una palabra de n símbolos tenga más de t errores."""
    p = np.asarray(p, dtype=float)
    return sum(comb(n, i) * p ** i * (1 - p) ** (n - i) for i in range(t + 1, n + 1))


def espectro_pesos(k, g0, g1, dmax=24):
    """Caminos que salen del estado 0 y vuelven a él por primera vez: {d: (a_d, B_d)}, con a_d el número de
    caminos de peso de salida d y B_d la suma de sus pesos de entrada (bits de información erróneos)."""
    S = 1 << (k - 1)
    c = VIT.salidas(1, 0, k, g0, g1)
    vivos = {1 << (k - 2): {(sum(c), 1): 1}}
    res = {}
    while vivos:
        nuevos = {}
        for s, tabla in vivos.items():
            for u in (0, 1):
                c = VIT.salidas(u, s, k, g0, g1)
                s2 = (u << (k - 2)) | (s >> 1)
                for (w, i), n in tabla.items():
                    w2, i2 = w + sum(c), i + u
                    if w2 > dmax:
                        continue
                    if s2 == 0:
                        a, b = res.get(w2, (0, 0))
                        res[w2] = (a + n, b + n * i2)
                    else:
                        t = nuevos.setdefault(s2, {})
                        t[(w2, i2)] = t.get((w2, i2), 0) + n
        vivos = nuevos
        assert S
    return dict(sorted(res.items()))


def cota_union(ebn0_db, k=VIT.K, g0=VIT.G0, g1=VIT.G1, R=0.5, dmax=24):
    esp = espectro_pesos(k, g0, g1, dmax)
    e = 10 ** (np.asarray(ebn0_db, dtype=float) / 10)
    return sum(b * qfun(np.sqrt(2 * R * d * e)) for d, (_, b) in esp.items())


def ebn0_para(ebn0, ber, objetivo=1e-5):
    """Eb/N0 a la que la curva cruza el objetivo (interpolación lineal de log10 BER)."""
    x, y = np.asarray(ebn0, float), np.log10(np.maximum(np.asarray(ber, float), 1e-30))
    for i in range(len(x) - 1):
        if y[i] >= math.log10(objetivo) > y[i + 1]:
            return x[i] + (math.log10(objetivo) - y[i]) * (x[i + 1] - x[i]) / (y[i + 1] - y[i])
    return float("nan")


def ebn0_sin_codigo(objetivo=1e-5):
    from scipy.optimize import brentq
    return brentq(lambda d: math.log10(float(ber_bpsk(d))) - math.log10(objetivo), 0, 15)


# ---------------------------------------------------------------- supervivientes del modelo de 37b
def rastrea_todos(decs, T):
    """Camino superviviente de cada uno de los 64 estados, rastreado desde el paso T (decisiones del modelo)."""
    caminos = []
    for s0 in range(64):
        s, cam = s0, [s0]
        for t in range(T - 1, -1, -1):
            s = ((s << 1) & 63) | ((decs[t] >> s) & 1)
            cam.append(s)
        caminos.append(cam[::-1])
    return np.array(caminos)


def trama_con_ruido(rng, T, ebn0):
    info = [rng.getrandbits(1) for _ in range(T)]
    c = VIT.codifica(info)
    sigma = math.sqrt(1 / (2 * 0.5 * 10 ** (ebn0 / 10)))
    m = [0] + [VIT.PEN] * 63
    decs = []
    for x, y in c:
        m, d = VIT.acs(m, VIT.cuantifica(1 - 2 * x + rng.gauss(0, sigma)),
                       VIT.cuantifica(1 - 2 * y + rng.gauss(0, sigma)))
        decs.append(d)
    return decs


def fusion_ejemplo():
    """Pasos atrás a los que se funden los 64 supervivientes en la trama de la figura (2 dB, semilla 11)."""
    import random
    T = 90
    cam = rastrea_todos(trama_con_ruido(random.Random(11), T, 2.0), T)
    return T - max(t for t in range(T + 1) if len(set(cam[:, t])) == 1)


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((EVID / f"{nombre}.json").read_text(encoding="utf-8"))


def ber_sim():
    return evidencia("37-ber")


def curva(nombre):
    """(Eb/N0, BER) simulados: 'q3', 'q1' (Viterbi blando y duro) o 'hamming'; sin los puntos sin errores."""
    d = ber_sim()
    filas = d["hamming"] if nombre == "hamming" else d["viterbi"][nombre]
    filas = [f for f in filas if f["errores"] > 0]
    return np.array([f["ebn0_db"] for f in filas]), np.array([f["ber"] for f in filas])


def cifras():
    r = {}
    # BPSK sin código y Shannon
    e5 = ebn0_sin_codigo(1e-5)
    r["sin_codigo_1e5"] = db(e5)
    r["ber_bpsk_7"] = cien(float(ber_bpsk(7.0)))
    r["shannon_lim"] = db(10 * math.log10(math.log(2)))
    r["shannon_r12"] = db(10 * math.log10(float(ebn0_shannon(0.5))))
    r["shannon_r89"] = db(10 * math.log10(float(ebn0_shannon(64 / 72))))
    # Hamming
    K = 64
    R = HAM.bits_paridad(K)
    r["ham_r"] = str(R)
    r["ham_n"] = str(K + R + 1)
    r["ham_tasa"] = coma(K / (K + R + 1), 3)
    r["ham_r_t2"] = str(hamming_r(64, 2))
    r["ham_74_tasa"] = coma(4 / 7, 3)
    r["ecc_p"] = cien(1e-6, 0)
    r["ecc_sin"] = cien(float(p_bloque(64, 0, 1e-6)))
    r["ecc_con"] = cien(float(p_bloque(72, 1, 1e-6)))
    r["ecc_mejora"] = coma(float(p_bloque(64, 0, 1e-6) / p_bloque(72, 1, 1e-6)), 0)
    # ejemplo de síndrome: dato fijo, error en la posición 37
    d = 0x0123456789ABCDEF
    c = HAM.codifica(d)
    _, s, uno, dos = HAM.decodifica(c ^ (1 << 37))
    r["xor_entradas"] = str(max(bin(HAM.mascara(j, K + R + 1)).count("1") for j in range(R)))
    r["rafaga_b"] = str((16 - 1) * 8 + 1)
    r["sind_37"] = str(s)
    r["sind_37_bin"] = format(s, "07b")
    _, s2, _, dos2 = HAM.decodifica(c ^ (1 << 37) ^ (1 << 5))
    r["sind_37_5"] = str(s2)
    r["pal_hex"] = format(c, "018X")
    # códigos convolucionales
    dfs = {k: min(espectro_pesos(k, *g, dmax=16)) for k, g in MEJORES.items()}
    for k, d_ in dfs.items():
        r[f"dfree_k{k}"] = str(d_)
    esp = espectro_pesos(VIT.K, VIT.G0, VIT.G1, 24)
    df = min(esp)
    r["dfree"] = str(df)
    r["bd_10"] = str(esp[df][1])
    r["ad_10"] = str(esp[df][0])
    r["bd_12"] = str(esp.get(df + 2, (0, 0))[1])
    r["bd_14"] = str(esp.get(df + 4, (0, 0))[1])
    r["gan_blanda"] = db(10 * math.log10(0.5 * df))
    r["gan_dura"] = db(10 * math.log10(0.5 * df / 2))
    r["gan_k3"] = db(10 * math.log10(0.5 * dfs[3]))
    r["gan_k9"] = db(10 * math.log10(0.5 * dfs[9]))
    r["estados"] = str(1 << (VIT.K - 1))
    r["lmax"] = str(2 * VIT.LMAX)
    r["pen"] = str(VIT.PEN)
    r["spread"] = str((VIT.K - 1) * 2 * VIT.LMAX)
    r["spread_pen"] = str(VIT.PEN + VIT.K * 2 * VIT.LMAX)
    r["w"] = str(VIT.W)
    r["mem_bits"] = coma((1 << VIT.A) * (1 << (VIT.K - 1)))
    r["pasos_max"] = str(1 << VIT.A)
    r["info_max"] = str((1 << VIT.A) - (VIT.K - 1))
    # BER simuladas
    try:
        b = ber_sim()
    except FileNotFoundError:
        b = None
    if b:
        ub = lambda e: float(cota_union(e))  # noqa: E731
        x3, y3 = curva("q3")
        x1, y1 = curva("q1")
        xh, yh = curva("hamming")
        e_q3, e_q1, e_h = ebn0_para(x3, y3), ebn0_para(x1, y1), ebn0_para(xh, yh)
        r["q3_1e5"] = db(e_q3, 1)
        r["q1_1e5"] = db(e_q1, 1)
        r["ham_1e5"] = db(e_h, 1)
        r["gan_q3_med"] = db(e5 - e_q3, 1)
        r["gan_q1_med"] = db(e5 - e_q1, 1)
        r["gan_ham_med"] = db(e5 - e_h, 1)
        r["blanda_sobre_dura"] = db(e_q1 - e_q3, 1)
        r["dist_shannon"] = db(e_q3 - 10 * math.log10(float(ebn0_shannon(0.5))), 1)
        r["bits_sim"] = coma(sum(f["bits"] for v in b["viterbi"].values() for f in v))
        r["dif_max"] = str(max(f["dif_max"] for v in b["viterbi"].values() for f in v))
        fila = {f["ebn0_db"]: f for f in b["viterbi"]["q3"]}
        r["ub_1e5"] = db(ebn0_para(np.linspace(2, 7, 501), cota_union(np.linspace(2, 7, 501))), 1)
        r["perdida_q3"] = db(e_q3 - ebn0_para(np.linspace(2, 7, 501), cota_union(np.linspace(2, 7, 501))), 1)
        r["q3_4db"] = cien(fila[4.0]["ber"])
        r["ub_4db"] = cien(ub(4.0))
        r["q3_3db"] = cien(fila[3.0]["ber"])
        r["ub_3db"] = cien(ub(3.0))
        r["ub_2db"] = cien(ub(2.0))
        r["q3_2db"] = cien(fila[2.0]["ber"])
        ras = b["rastreo"]
        for e, v in ras.items():
            r[f"ras_{e[0]}_8"] = cien(v["8"])
            r[f"ras_{e[0]}_36"] = cien(v["36"])
            r[f"ras_{e[0]}_63"] = cien(v["63"])
        r["seg_sim"] = coma(b["segundos"], 0)
    r["fusion"] = str(fusion_ejemplo())
    # ejercicios
    r["klmax"] = str(VIT.K * 2 * VIT.LMAX)
    r["e9_pen"] = str(4 * 2 * VIT.LMAX + 1)
    r["e9_cota"] = str(4 * 2 * VIT.LMAX + 1 + 5 * 2 * VIT.LMAX)
    try:
        r["lut_e10_ecp5"] = coma(evidencia("37-e10-aleatorizador-8")["sintesis"]["ecp5"]["recursos"]["lut"])
    except (FileNotFoundError, KeyError):
        pass
    r["ej3_r13"] = db(10 * math.log10(float(ebn0_shannon(1 / 3))))
    r["ej4_w0"] = str(next(w for w in range(4, 16) if VIT.K * 2 * VIT.LMAX < 2 ** (w - 1)))
    palabras = 2 ** 30 // 8
    pw = 1 - (1 - 1e-12) ** 64
    r["ej5_palabras"] = coma(palabras)
    r["ej5_pw"] = cien(pw)
    r["ej5_hora"] = cien(pw * palabras)
    r["ej5_dia"] = cien(comb(72, 2) * (24e-12) ** 2)
    r["ej5_repaso"] = cien(24 * comb(72, 2) * (1e-12) ** 2)
    r["ej5_c72"] = coma(comb(72, 2))
    c6 = VIT.codifica([1, 0, 1, 1] + [0] * 6)
    r["ej6_cod"] = " ".join(f"{a}{b}" for a, b in c6)
    e5l = 10 ** 0.5
    r["ej6_term"] = cien(36 * float(qfun(math.sqrt(2 * 0.5 * 10 * e5l))))
    r["ej6_bpsk"] = cien(float(qfun(math.sqrt(2 * e5l))))
    r["ej6_b11"] = str(min(w for w, _ in [(sum(a + b for a, b in VIT.codifica([1, 1] + [0] * 6)), 0)]))
    # GF(8) con x^3 + x + 1
    v, tabla = 1, []
    for i in range(7):
        tabla.append(f"α{str(i).translate(str.maketrans('0123456', '⁰¹²³⁴⁵⁶'))} = {v:03b}")
        v <<= 1
        if v & 8:
            v ^= 0b1011
    r["ej7_tabla"] = "; ".join(tabla)
    r["ej7_rafaga"] = str((2 - 1) * 3 + 1)
    try:
        r["ej8_blanda"] = coma(2 * 10 ** (-(e5 - e_q3) / 10), 2) + " W"
        r["ej8_dura"] = coma(2 * 10 ** (-(e5 - e_q1) / 10), 2) + " W"
    except NameError:
        pass
    r["ej11_ciclos"] = coma(2 * (1 << VIT.A) + 3)
    r["ej11_bits_4096"] = coma(1 << 13) + " × 64 = " + coma((1 << 13) * 64)
    r["ej11_ventana"] = coma(64 * 5 * VIT.K)
    # aleatorizador
    r["periodo"] = str(2 ** 7 - 1)
    # síntesis
    for dis, nom in (("37a-hamming", "a"), ("37b-viterbi", "b"), ("37c-aleatorizador", "c")):
        try:
            ev = evidencia(dis)["sintesis"]
        except (FileNotFoundError, KeyError):
            continue
        for fam, s in ev.items():
            if fam in ("ice40", "ecp5") and s.get("fmax_mhz"):
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) or float(v).is_integer() \
                        else coma(v, 1)
            if fam == "kria" and s.get("wns_ns") is not None:
                r[f"wns_{nom}_kria"] = coma(s["wns_ns"], 2) + " ns"
                r[f"objetivo_{nom}_kria"] = coma(s["objetivo_mhz"]) + " MHz"
    try:
        r["lut1_a_gowin"] = str(evidencia("37a-hamming")["sintesis"]["gowin"]["celdas"].get("LUT1", 0))
    except (FileNotFoundError, KeyError):
        pass
    try:
        eb = evidencia("37b-viterbi")["sintesis"]
        lut = eb["ecp5"]["recursos"]["lut"]
        r["lut_por_acs_ecp5"] = coma(lut / (1 << (VIT.K - 1)), 0)
        if eb.get("ecp5", {}).get("fmax_mhz"):
            r["mbps_ecp5"] = coma(eb["ecp5"]["fmax_mhz"] / 2, 0) + " Mbit/s"
        r["ej11_mbps"] = coma(eb["ecp5"]["fmax_mhz"] * ((1 << VIT.A) - (VIT.K - 1)) / (2 * (1 << VIT.A) + 3), 1) \
            + " Mbit/s"
        r["mbps_kria"] = coma(eb["kria"]["objetivo_mhz"] // 2) + " Mbit/s"
        r["ratio_b_ice40"] = coma(eb["ice40"]["recursos"]["lut"] / eb["ecp5"]["recursos"]["lut"], 1)
        r["ff_metricas"] = str((1 << (VIT.K - 1)) * VIT.W)
    except (FileNotFoundError, KeyError):
        pass
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
