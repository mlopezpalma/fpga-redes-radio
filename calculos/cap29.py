"""Cifras del capítulo 29 (Multitasa: CIC, diezmado e interpolación): {=cap29.clave}.

Todo sale de aquí: de los modelos de hdl/29a-cic, hdl/29b-polifasico y de las soluciones 29-e9 y 29-e10, de la
evidencia del banco (evidencia/*.json) o de NumPy. figuras/29_graficas.py y 29_figuras.py usan estas funciones.

Uso: python calculos/cap29.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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
sys.path.insert(0, str(REPO))


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


CIC = _modelo("hdl/29a-cic", "modelo_29a")
POLI = _modelo("hdl/29b-polifasico", "modelo_29b")
PODA = _modelo("soluciones/29-e9-cic-poda", "modelo_24e9")
INTERP = _modelo("soluciones/29-e10-cic-interp", "modelo_24e10")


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


# ---------------------------------------------------------------- teoría
def h_cic(f, r=16, n=4, m=1):
    """|H(f)|/G, f en ciclos por muestra de la entrada."""
    return CIC.respuesta(f, r, n, m)


def caida_db(nu, r=16, n=4, m=1):
    """Caída en dB a la frecuencia nu (ciclos por muestra de la SALIDA del CIC)."""
    return 20 * math.log10(float(h_cic(nu / r, r, n, m)))


def caida_aprox_db(nu, r=16, n=4, m=1):
    """Taylor: −N·(π²/6)·((RM)² − 1)·(nu/R)² en neperios → dB."""
    x = (math.pi * nu / r) ** 2 / 6 * ((r * m) ** 2 - 1)
    return -n * x * 20 / math.log(10)


def rechazo_db(nub, r=16, n=4, m=1):
    """Peor rechazo del plegado para una banda útil [0, nub] (en ciclos por muestra de salida): la respuesta
    mínima de la banda útil frente a la máxima de las bandas que caen encima, k ± nub alrededor de k = 1…R/2."""
    nu = np.linspace(0, nub, 400)
    util = h_cic(nu / r, r, n, m).min()
    peor = 0.0
    for k in range(1, r // 2 + 1):
        for s in (k - nu, k + nu):
            s = s[s <= r / 2]
            if len(s):
                peor = max(peor, float(h_cic(s / r, r, n, m).max()))
    return 20 * math.log10(util / peor)


def rechazo_aprox_db(nub, n=4):
    return 20 * n * np.log10((1 - np.asarray(nub)) / np.asarray(nub))


def bits_crecen(r, n, m=1, b_in=16, exacto=True):
    return b_in + (math.ceil(n * math.log2(r * m) - 1e-12) if exacto else n * CIC.log2_techo(int(r) * m))


def var_medida_poda(muestras=40000, semilla=24, poda=None):
    rng = random.Random(semilla)
    xs = [rng.randrange(-32768, 32768) for _ in range(muestras)]
    p = PODA.PODA if poda is None else poda
    ys = CIC.cic(xs, poda=p)
    b = CIC.bits()
    ex = [v / 2 ** (b - CIC.WOUT) for v in CIC.cic_exacto([0] * (CIC.N - 1) + xs)]
    e = np.array(ys) - np.array(ex)
    return float(e.var()), float(e.mean())


def poda_para(wout):
    return CIC.poda_hogenauer(CIC.R, CIC.N, CIC.M, CIC.WIN, wout)


def var_medida_wout(wout, muestras=20000, semilla=7):
    rng = random.Random(semilla)
    xs = [rng.randrange(-32768, 32768) for _ in range(muestras)]
    p = poda_para(wout)
    b = CIC.bits()
    ys = CIC.cic(xs, wout=wout, poda=p)
    ex = [v / 2 ** (b - wout) for v in CIC.cic_exacto([0] * (CIC.N - 1) + xs)]
    e = np.array(ys) - np.array(ex)
    return float(e.var()), CIC.varianza_teorica(p)


def respuesta_fir(c, f, frac=17):
    c = np.asarray(c, dtype=float) / 2 ** frac
    n = np.arange(len(c))
    return np.abs(np.exp(-2j * np.pi * np.outer(f, n)) @ c)


def cadena(f1):
    """Respuesta de CIC (R=16, N=4) seguido del compensador cuantificado de 29b, f1 a la tasa fs/16."""
    return h_cic(np.asarray(f1) / 16) * respuesta_fir(POLI.COEF, f1)


def tono_por_cadena(f_in, n_sal=256, amp=30000):
    """Amplitud de salida (relativa) de un tono de frecuencia f_in (ciclos por muestra de entrada del CIC)
    que atraviesa los dos modelos bit a bit: CIC de 29a y polifásico de 29b."""
    n = (n_sal + 60) * 32
    xs = [round(amp * math.cos(2 * math.pi * f_in * k)) for k in range(n)]
    y1 = CIC.cic(xs)
    y2 = POLI.poli(y1)
    y = np.array(y2[40:40 + n_sal], dtype=float)
    return float(np.sqrt(2 * np.mean((y - y.mean()) ** 2))) / amp


def ahorro_ff(poda, n=4, m=1):
    return sum(poda[:n]) + (1 + m) * sum(poda[n:2 * n])


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    r = {}
    R, N, M = CIC.R, CIC.N, CIC.M
    r["R"], r["N"] = str(R), str(N)
    r["B_29a"] = str(CIC.bits())
    r["G_29a"] = coma(CIC.ganancia())
    r["log2G_29a"] = str(int(math.log2(CIC.ganancia())))
    r["bits_poli"] = str(POLI.WA)
    # caída y plegado
    r["caida_02"] = db(caida_db(0.2), 2)
    r["caida_02_aprox"] = db(caida_aprox_db(0.2), 2)
    r["caida_04"] = db(caida_db(0.4), 2)
    r["caida_04_aprox"] = db(caida_aprox_db(0.4), 2)
    r["rechazo_02"] = db(rechazo_db(0.2))
    r["rechazo_02_aprox"] = db(float(rechazo_aprox_db(0.2)))
    r["rechazo_04"] = db(rechazo_db(0.4))
    r["rechazo_04_aprox"] = db(float(rechazo_aprox_db(0.4)))
    r["rechazo_01_n5"] = db(rechazo_db(0.1, 16, 5))
    # bits
    r["bits_16_128"] = str(bits_crecen(128, 4) - bits_crecen(16, 4))
    r["ruido_cic"] = db(10 * math.log10(16))
    r["B_r25"] = str(bits_crecen(25, 4, 1, 16))
    r["B_r25_hdl"] = str(bits_crecen(25, 4, 1, 16, exacto=False))
    r["B_r5"] = str(CIC.bits(5, 3, 2, 12))
    r["B_r5_exacto"] = str(bits_crecen(5, 3, 2, 12))
    r["gan_r5"] = coma(10 ** 3 / 2 ** 12, 4)
    r["gan_r5_db"] = db(20 * math.log10(10 ** 3 / 2 ** 12), 2)
    # poda
    p = PODA.PODA
    r["poda"] = ", ".join(str(v) for v in p[:-1]) + " y " + str(p[-1])
    r["poda_int"] = ", ".join(str(v) for v in p[:N])
    r["poda_peine"] = ", ".join(str(v) for v in p[N:2 * N])
    r["poda_sal"] = str(p[-1])
    f2 = [CIC.f2_etapa(j) for j in range(1, 2 * N + 1)]
    r["f2_1"] = coma(float(f2[0]), 0)
    r["f1_amp"] = coma(int(round(math.sqrt(f2[0]))))
    r["log2f_1"] = coma(0.5 * math.log2(f2[0]), 2)
    r["f2_ult"] = str(f2[-1])
    r["log_sigma_t"] = coma(p[-1] - 0.5 * math.log2(12), 2)
    r["log_6n"] = coma(0.5 * math.log2(6 / N), 3)
    r["ahorro_ff"] = str(ahorro_ff(p))
    r["total_ff_datos"] = str((2 + M) * N * CIC.bits())
    vm, mm = var_medida_poda()
    vt = CIC.varianza_teorica(p)
    r["var_med"] = coma(vm, 3) + " LSB²"
    r["var_teo"] = coma(vt, 3) + " LSB²"
    r["var_trunc"] = coma(1 / 12, 3) + " LSB²"
    r["media_poda"] = coma(mm, 2) + " LSB"
    r["sigma_med"] = coma(math.sqrt(vm), 2) + " LSB"
    # compensador y cadena
    c = POLI.COEF
    f = np.linspace(0, 0.5, 4001)
    hc = respuesta_fir(c, f)
    tot = cadena(f)
    pb, sb = f <= POLI.BANDAS[0], f >= POLI.BANDAS[1]
    r["comp_tomas"] = str(POLI.N)
    r["comp_K"] = str(POLI.K)
    r["comp_atenuacion"] = db(-20 * math.log10(hc[sb].max()))
    r["comp_max"] = db(20 * math.log10(hc[pb].max()), 2)
    r["cadena_rizado"] = db(20 * math.log10(tot[pb].max() / tot[pb].min()), 3)
    r["cadena_atenuacion"] = db(-20 * math.log10(tot[sb].max() / tot[0]))
    r["comp_suma"] = coma(sum(c) / 2 ** 17, 5)
    r["comp_l1"] = coma(sum(abs(v) for v in c) / 2 ** 17, 3)
    r["comp_cmax"] = coma(max(c))
    r["comp_wa"] = str(POLI.wa_minimo(c))
    r["cadena_paso_med"] = db(20 * math.log10(tono_por_cadena(0.15 / 16)), 2)
    r["cadena_paso_teo"] = db(20 * math.log10(float(cadena(np.array([0.15]))[0])), 2)
    # coste: un FIR único que diezma por 32 (regla de harris) frente a la cadena
    tr = 0.1 / 32                      # transición 0,2–0,3 de la tasa final, en ciclos por muestra de entrada
    n_unico = 60 / (22 * tr)
    r["fir_unico"] = coma(int(round(n_unico, -1)))
    r["fir_unico_por_muestra"] = coma(n_unico / 32, 0)
    r["cadena_por_muestra"] = coma(POLI.N / (16 * POLI.D), 2)
    r["mult_directo"] = str(POLI.N)
    r["mult_poli"] = str(POLI.K)
    # placa: Colorlight i5 a 25 MHz
    fclk = 25e6
    r["i5_fs1"] = coma(fclk / 16 / 1e6, 4) + " MS/s"
    r["i5_fs2"] = coma(fclk / 32 / 1e3, 2) + " kS/s"
    r["i5_cero"] = coma(fclk / 16 / 1e6, 4) + " MHz"
    r["i5_fp"] = coma(0.2 * fclk / 16 / 1e3, 1) + " kHz"
    r["i5_fcw_cero"] = coma(round(fclk / 16 / fclk * 2 ** 32))
    # interpolación
    r["int_G"] = coma(8 ** 3 // 8)
    r["int_sh"] = str(INTERP.SH)
    r["int_B"] = str(INTERP.B)
    # ejercicios
    r["ej5_B"] = str(bits_crecen(64, 5, 1, 2))
    r["ej5_G"] = coma(64 ** 5)
    r["ej5_log2G"] = str(int(math.log2(64 ** 5)))
    r["ej5_fs"] = coma(3.072e6 / 64 / 1e3, 0) + " kHz"
    r["ej6_caida"] = db(caida_db(0.2, 32, 5), 2)
    r["ej6_aprox"] = db(caida_aprox_db(0.2, 32, 5), 2)
    r["ej6_rechazo"] = db(rechazo_db(0.2, 32, 5))
    r["ej6_rechazo_aprox"] = db(float(rechazo_aprox_db(0.2, 5)))
    r["ej6_n90"] = str(next(n for n in range(1, 30) if float(rechazo_aprox_db(0.2, n)) > 90))
    r["ej6_por_etapa"] = db(float(rechazo_aprox_db(0.2, 1)), 2)
    fs1 = 100e6 / 16
    r["ej7_fs1"] = coma(fs1 / 1e6, 2) + " MS/s"
    r["ej7_directo"] = coma(POLI.N * fs1 / 1e6, 0) + " millones"
    r["ej7_poli"] = coma(POLI.N * fs1 / 2 / 1e6, 0) + " millones"
    r["ej7_ciclos"] = str(int(100e6 / (fs1 / 2)))
    r["ej7_mac"] = str(math.ceil(POLI.N / int(100e6 / (fs1 / 2))))
    nu_img = 1 - 0.1           # imagen de un tono de 0,1·fs_baja tras L = 8
    r["ej8_img"] = db(20 * math.log10(float(h_cic(nu_img / 8, 8, 3)) / float(h_cic(0.1 / 8, 8, 3))))
    r["ej8_img_aprox"] = db(-float(rechazo_aprox_db(0.1, 3)))
    # síntesis
    for d, nom in (("29a-cic", "a"), ("29b-polifasico", "b"), ("29-e9-cic-poda", "e9"), ("29-e10-cic-interp", "e10")):
        try:
            ev = evidencia(d).get("sintesis", {})
        except FileNotFoundError:
            continue
        for fam, s in ev.items():
            if s.get("fmax_mhz") and fam in ("ice40", "ecp5", "kria"):
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 0)
            if "wns_ns" in s:
                r[f"wns_{nom}_kria"] = coma(s["wns_ns"], 2) + " ns"
                r[f"objetivo_{nom}_kria"] = coma(s["objetivo_mhz"]) + " MHz"
    try:
        ea, ee = evidencia("29a-cic")["sintesis"], evidencia("29-e9-cic-poda")["sintesis"]
        r["ff_ahorro_ecp5"] = coma(ea["ecp5"]["recursos"]["ff"] - ee["ecp5"]["recursos"]["ff"])
        r["ratio_lut_ice40"] = coma(ea["ice40"]["recursos"]["lut"] / max(1, ea["ecp5"]["recursos"]["lut"]), 0)
    except (FileNotFoundError, KeyError):
        pass
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False, indent=0)
