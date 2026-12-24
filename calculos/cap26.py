"""Cifras del capítulo 26 (Filtros FIR): {=cap26.clave}.

Todo sale de aquí: del modelo de hdl/26a-fir (coeficientes y cálculo bit a bit), de los modelos de las
soluciones 26-e9 y 26-e10, de SciPy (remez, ventanas, freqz) y de la evidencia del banco (evidencia/*.json).
Las funciones las usan también figuras/26_graficas.py y figuras/26_figuras.py.

Uso: python calculos/cap26.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import re
import sys
from pathlib import Path

import numpy as np
from scipy import signal

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


FIR = _modelo("hdl/26a-fir", "modelo_26a")
SIS = _modelo("soluciones/26-e9-fir-sistolico", "modelo_21e9")
HIL = _modelo("soluciones/26-e10-fir-hilbert", "modelo_21e10")
C = np.array(FIR.COEF, dtype=np.int64)          # coeficientes enteros de 26a (Q1.17)
H = C / 2 ** FIR.FRAC                            # los mismos, como fracción
FP, FS = 0.1, 0.2                                # bordes de la banda de paso y de la eliminada (× fs)
REJILLA = 1 << 15


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def db(v, dec=1):
    return coma(v, dec) + " dB"


# ---------------------------------------------------------------- respuesta y diseño
def respuesta(h, n=REJILLA):
    """(f en ciclos por muestra, H complejo) de 0 a 0,5."""
    w, Hf = signal.freqz(h, worN=n, fs=1)
    return w, Hf


def eliminada_db(h, fs=FS):
    w, Hf = respuesta(h)
    return float(20 * np.log10(np.abs(Hf[w >= fs]).max()))


def rizado_db(h, fp=FP):
    w, Hf = respuesta(h)
    a = np.abs(Hf[w <= fp])
    return float(20 * np.log10(a.max() / a.min()))


def remez(n, peso=10, fp=FP, fs=FS):
    return signal.remez(n, [0, fp, fs, 0.5], [1, 0], weight=[1, peso], fs=1)


def cuantifica(h, b):
    """Coeficientes redondeados a b bits con signo (Q1.(b−1))."""
    return np.round(h * 2 ** (b - 1)) / 2 ** (b - 1)


def suelo_rms_db(n, b):
    """Valor eficaz del error de la respuesta: √(N/12)·q, con q = 2^−(b−1)."""
    return 20 * math.log10(math.sqrt(n / 12) * 2.0 ** (-(b - 1)))


def kaiser_n(a, df):
    return (a - 7.95) / (2.285 * 2 * math.pi * df) + 1


def kaiser_beta(a):
    if a > 50:
        return 0.1102 * (a - 8.7)
    if a >= 21:
        return 0.5842 * (a - 21) ** 0.4 + 0.07886 * (a - 21)
    return 0.0


def kaiser_fir(n, beta, fc=(FP + FS) / 2):
    return signal.firwin(n, fc, window=("kaiser", beta), fs=1)


def estimacion_pm(dp, ds, df):
    """Estimación de Kaiser del orden de un equirrizado: N ≈ (−20·log10 √(δp·δs) − 13)/(14,6·Δf) + 1."""
    return (-20 * math.log10(math.sqrt(dp * ds)) - 13) / (14.6 * df) + 1


def n_minimo_pm(a_obj, peso=10, desde=9):
    """Tomas impares mínimas con las que remez llega a a_obj dB en la banda eliminada."""
    for n in range(desde, 301, 2):
        if -eliminada_db(remez(n, peso)) >= a_obj:
            return n
    return None


def alternancias(h, peso=10):
    """Error ponderado E = W·(A − D) en las dos bandas, con sus bordes, y los índices de sus extremos."""
    n = len(h)
    w = np.concatenate([np.linspace(0, FP, 4000), np.linspace(FS, 0.5, 8000)])
    k = np.arange(n) - (n - 1) / 2
    a = np.cos(2 * np.pi * np.outer(w, k)) @ np.asarray(h)          # amplitud real A(ω)
    e = np.where(w <= FP, a - 1, peso * a)
    tope = np.abs(e).max()
    ext = []
    for banda in (np.arange(4000), np.arange(4000, 12000)):
        eb = e[banda]
        for i in range(len(eb)):
            iz, de = eb[max(i - 1, 0)], eb[min(i + 1, len(eb) - 1)]
            if ((eb[i] >= iz and eb[i] >= de) or (eb[i] <= iz and eb[i] <= de)) and abs(eb[i]) > 0.97 * tope:
                ext.append(banda[i])
    return w, e, sorted(set(ext))


def ganancia_ruido(h, n=200_000, semilla=21):
    """σ²_y/σ²_x medida con ruido blanco frente a Σh²."""
    x = np.random.default_rng(semilla).uniform(-1, 1, n)
    y = signal.lfilter(h, [1], x)[len(h):]
    return float(np.var(y) / np.var(x[len(h):])), float(np.sum(np.asarray(h) ** 2))


def evidencia(nombre):
    ruta = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(ruta.read_text(encoding="utf-8")).get("sintesis", {}) if ruta.exists() else {}


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    n = FIR.N
    r["n"] = str(n)
    r["m"] = str((n - 1) // 2)
    r["mult"] = str((n + 1) // 2)
    r["l1"] = coma(float(np.abs(H).sum()), 3)
    r["l1_c"] = coma(int(np.abs(C).sum()))
    r["suma_c"] = coma(int(C.sum()))
    r["wa"] = str(FIR.wa_minimo(FIR.COEF))
    r["wa_ingenua"] = str(FIR.WX + FIR.WC + math.ceil(math.log2(n)))
    r["log2_l1"] = coma(math.log2(np.abs(C).sum()), 2)
    pc = FIR.peor_caso()
    acc = sum(int(a) * b for a, b in zip(C, reversed(pc)))
    r["acc_peor"] = coma(acc)
    r["acc_peor_frac"] = coma(acc / 2 ** (FIR.WA - 1), 3)
    r["y_peor"] = coma(acc / 2 ** FIR.FRAC / 32768, 3)

    hf = remez(n)
    r["at_float"] = db(-eliminada_db(hf))
    r["rizado_float"] = coma(rizado_db(hf), 4) + " dB"
    r["at_26a"] = db(-eliminada_db(H))
    r["rizado_26a"] = coma(rizado_db(H), 4) + " dB"
    for b in (10, 12, 14, 16):
        r[f"at_b{b}"] = db(-eliminada_db(cuantifica(hf, b)))
        r[f"suelo_b{b}"] = db(suelo_rms_db(n, b))
    r["suelo_b18"] = db(suelo_rms_db(n, 18))
    bmin = next(b for b in range(6, 25) if -eliminada_db(cuantifica(hf, b)) >= -eliminada_db(hf) - 1)
    r["b_min"] = str(bmin)
    pico = [eliminada_db(cuantifica(hf, b)) - eliminada_db(hf) for b in range(8, 13)]
    sobre = [eliminada_db(cuantifica(hf, b)) - suelo_rms_db(n, b) for b in range(8, 12)]
    r["pico_sobre_rms"] = db(float(np.mean(sobre)))
    del pico
    # error de coeficientes con B = 12: cota y medida
    e = cuantifica(hf, 12) - hf
    w, E = respuesta(e)
    r["e12_max"] = coma(float(np.abs(E).max()) * 1e4, 2) + "·10⁻⁴"
    r["e12_cota"] = coma(float(np.abs(e).sum()) * 1e4, 2) + "·10⁻⁴"
    r["e12_cota_peor"] = coma(n * 2.0 ** -12 * 1e4, 2) + "·10⁻⁴"
    r["e12_rms"] = coma(float(np.sqrt(np.mean(np.abs(E) ** 2))) * 1e4, 2) + "·10⁻⁴"
    r["e12_rms_teo"] = coma(math.sqrt(n / 12) * 2.0 ** -11 * 1e4, 2) + "·10⁻⁴"

    # Kaiser: 80 dB con Δf = 0,1
    a, df = 80, FS - FP
    beta = kaiser_beta(a)
    nk = math.ceil(kaiser_n(a, df))
    nk += 1 - nk % 2
    hk = kaiser_fir(nk, beta)
    r["k_beta"] = coma(beta, 2)
    r["k_n_formula"] = coma(kaiser_n(a, df), 1)
    r["k_n"] = str(nk)
    r["k_at"] = db(-eliminada_db(hk))
    r["k_rizado"] = coma(rizado_db(hk), 4) + " dB"
    hk41 = kaiser_fir(n, beta)
    r["k41_at"] = db(-eliminada_db(hk41))
    # estimación del equirrizado
    ds = 10 ** (-80 / 20)
    r["pm_est"] = coma(estimacion_pm(10 * ds, ds, df), 1)
    r["pm_n80"] = str(n_minimo_pm(80))
    r["pm_n60"] = str(n_minimo_pm(60))
    r["pm_est60"] = coma(estimacion_pm(10 * 1e-3, 1e-3, df), 1)
    r["ahorro_pm"] = coma(100 * (1 - n / nk), 0) + " %"
    w, err, ext = alternancias(hf)
    r["n_alternancias"] = str(len(ext))
    r["alt_teo"] = str((n - 1) // 2 + 2)
    # retardo de grupo
    r["retardo_48k"] = coma((n - 1) / 2 / 48e3 * 1e6, 0) + " µs"
    r["retardo_1m"] = coma((n - 1) / 2 / 1e6 * 1e6, 0) + " µs"
    # ganancia de ruido
    g_med, g_teo = ganancia_ruido(H)
    r["gr_teo"] = coma(g_teo, 4)
    r["gr_med"] = coma(g_med, 4)
    r["gr_db"] = db(10 * math.log10(g_teo), 2)
    # ventana: lóbulo lateral de la rectangular y de Hamming con N = 41
    for nombre, win in (("rect", "boxcar"), ("hamming", "hamming"), ("blackman", "blackman")):
        hw = signal.firwin(n, (FP + FS) / 2, window=win, fs=1)
        r[f"v_{nombre}"] = db(-eliminada_db(hw))
    r["gibbs"] = coma(100 * (np.abs(respuesta(signal.firwin(201, 0.15, window="boxcar", fs=1))[1]).max() - 1), 1) + " %"
    # soluciones
    r["e9_n"] = str(SIS.N)
    r["e9_lat"] = str(SIS.N + 2)
    hil = np.array(HIL.COEF)
    r["e10_n"] = str(HIL.N)
    r["e10_nocero"] = str(int(np.count_nonzero(hil[: (HIL.N + 1) // 2])))
    # síntesis
    for nombre, pref in (("26a-fir", "a"), ("26-e9-fir-sistolico", "e9"), ("26-e10-fir-hilbert", "e10")):
        ev = evidencia(nombre)
        for fam in ("ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
            if fam in ev and "recursos" in ev[fam]:
                for k, v in ev[fam]["recursos"].items():
                    r[f"{pref}_{k}_{fam}"] = coma(int(v))
                if ev[fam].get("fmax_mhz") and fam != "gowin":
                    r[f"{pref}_fmax_{fam}"] = coma(ev[fam]["fmax_mhz"], 1) + " MHz"
        k = ev.get("kria", {})
        if "recursos" in k:
            for kk, v in k["recursos"].items():
                r[f"{pref}_{kk}_kria"] = coma(v if isinstance(v, float) and not v.is_integer() else int(v))
            r[f"{pref}_objetivo_kria"] = f"{k['objetivo_mhz']} MHz"
            r[f"{pref}_wns_kria"] = coma(k["wns_ns"], 3) + " ns"
            r[f"{pref}_cumple_kria"] = "cumple" if k["cumple"] else "no cumple"
    if "a_fmax_ecp5" in r:
        f = evidencia("26a-fir")["ecp5"]["fmax_mhz"]
        r["a_msps_ecp5"] = coma(f, 0) + " millones de muestras por segundo"
        r["a_gmac_ecp5"] = coma(f * n / 1000, 2) + " GMAC/s"
    # ejercicios
    a5, df5 = 60, 1 / 48
    b5 = kaiser_beta(a5)
    n5 = kaiser_n(a5, df5)
    n5i = math.ceil(n5); n5i += 1 - n5i % 2
    p5 = estimacion_pm(1e-3, 1e-3, df5)
    p5i = math.ceil(p5); p5i += 1 - p5i % 2
    r.update({"ej5_beta": coma(b5, 3), "ej5_nk": coma(n5, 1), "ej5_nki": str(n5i), "ej5_np": coma(p5, 1),
              "ej5_npi": str(p5i), "ej5_mk": str((n5i + 1) // 2), "ej5_mp": str((p5i + 1) // 2)})
    r["ej6_wa"] = str(12 + math.ceil(math.log2(70000)))
    r["ej6_ingenua"] = str(12 + 16 + math.ceil(math.log2(63)))
    r["ej6_ymax"] = coma(2048 * 70000 // 2 ** 15)
    r["ej6_bits"] = str((2048 * 70000 // 2 ** 15).bit_length() + 1)
    piso = suelo_rms_db(41, 14)
    sob = float(np.mean([eliminada_db(cuantifica(remez(n), b)) - suelo_rms_db(n, b) for b in range(8, 12)]))
    r["ej7_rms"] = db(piso)
    r["ej7_pico"] = db(piso + sob)
    bb = next(b for b in range(8, 40) if suelo_rms_db(41, b) + sob <= -90)
    bb201 = next(b for b in range(8, 40) if suelo_rms_db(201, b) + sob <= -90)
    r["ej7_b"] = str(bb)
    r["ej7_b201"] = str(bb201)
    r["ej7_dif"] = coma(10 * math.log10(201 / 41), 1) + " dB"
    ev = evidencia("26a-fir")
    if "ecp5" in ev:
        f_ = ev["ecp5"]["fmax_mhz"]
        r["ej8_lat_ns"] = coma(4 / f_ * 1e3, 1) + " ns"
        r["ej8_total"] = coma((n - 1) / 2 + 4 / f_, 2) + " µs"
    r["ej11_k8"] = db(-eliminada_db(kaiser_fir(n, 8.0)))
    # caminos críticos: informe de nextpnr (ECP5) y de Vivado (K26) guardados en evidencia/caminos/
    cam = REPO / "evidencia" / "caminos"
    if (cam / "26a-fir-ecp5.txt").exists():
        txt = (cam / "26a-fir-ecp5.txt").read_text(encoding="utf-8")
        blq = txt.split("Critical path report for clock")[1].split("Info: Critical path report")[0]
        lg = [float(x) for x in re.findall(r"logic\s+([\d.]+)", blq)]
        ru = [float(x) for x in re.findall(r"routing\s+([\d.]+)", blq)]
        r["cam_mult_ecp5"] = coma(max(lg), 2) + " ns"
        r["cam_rutado_ecp5"] = coma(sum(ru), 2) + " ns"
        r["cam_total_ecp5"] = coma(sum(lg) + sum(ru) + 0.52, 2) + " ns"
    if (cam / "26a-fir-kria-tiempos.txt").exists():
        txt = (cam / "26a-fir-kria-tiempos.txt").read_text(encoding="utf-8")
        blq = txt.split("Max Delay Paths")[1]
        r["cam_fo_kria"] = re.search(r"net \(fo=(\d+), routed\)", blq).group(1)
        r["cam_rutado_kria"] = coma(float(re.search(r"net \(fo=\d+, routed\)\s+([\d.]+)", blq).group(1)), 3) + " ns"
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
