"""Cifras del capítulo 4 (Aritmética en hardware): {=cap04.clave}.

Todo sale de aquí: del modelo de hdl/04a-coma-fija y de los de soluciones/04-e9-mac y 04-e10-booth, de la
evidencia del banco (evidencia/04a-coma-fija.json y el camino crítico de Vivado en evidencia/caminos/) o de NumPy.
Las funciones las usan también figuras/04_graficas.py y figuras/04_figuras.py.

Uso: python calculos/cap04.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import random
import re
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


CF = _modelo("hdl/04a-coma-fija", "modelo_04a")
MAC = _modelo("soluciones/04-e9-mac", "modelo_04e9")
BOOTH = _modelo("soluciones/04-e10-booth", "modelo_04e10")
MODOS = ["truncar", "empates arriba", "convergente", "lejos de cero"]


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pot2(e):
    """2 elevado a e en Unicode: 2⁻¹⁵."""
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    return "2" + str(e).translate(sup)


# ---------------------------------------------------------------- teoría
def c2(bits, w):
    """Valor en complemento a dos de un patrón de w bits."""
    return bits - (1 << w) if bits >> (w - 1) else bits


def rango(m, n):
    """(mínimo, máximo, resolución) de Qm.n con m bits enteros contando el signo."""
    return -2.0 ** (m - 1), 2.0 ** (m - 1) - 2.0 ** -n, 2.0 ** -n


def bits_acumulador(w, k):
    return w + math.ceil(math.log2(k))


def sesgo_truncar(k):
    """Media y varianza del error al truncar k bits, en unidades de q (LSB de salida)."""
    return -0.5 * (1 - 2.0 ** -k), (1 - 2.0 ** (-2 * k)) / 12


def sesgo_arriba(k):
    return 2.0 ** (-k - 1)


def errores(modo, n=200_000, k=15, semilla=4):
    """Error del redondeo del modelo de 04a en LSB de salida, con productos Q1.15 · Q1.15 al azar."""
    rng = np.random.default_rng(semilla)
    a = rng.integers(-(1 << 15), 1 << 15, n)
    b = rng.integers(-(1 << 15), 1 << 15, n)
    p = [int(x) * int(y) for x, y in zip(a, b)]
    r = np.array([CF.redondea(v, k, modo) for v in p], dtype=np.int64)
    return (r * (1 << k) - np.array(p, dtype=object)).astype(np.float64) / (1 << k)


def deriva(n=20_000, k=2, semilla=4):
    """Error acumulado (en LSB) al sumar n muestras divididas entre 2^k (quitar k bits) en cada modo, frente a la
    suma exacta: el caso de un promedio o de un diezmado que descarta pocos bits."""
    rng = np.random.default_rng(semilla)
    x = [int(v) for v in rng.integers(-(1 << 15), 1 << 15, n)]
    return {m: np.cumsum([CF.redondea(v, k, m) - v / (1 << k) for v in x]) for m in range(4)}


def acumular(ks, ensayos=400, semilla=4):
    """Desviación típica del error (LSB) de una suma de K productos: redondeando cada uno o una vez al final."""
    rng = random.Random(semilla)
    cada, final = [], []
    for k in ks:
        e1, e2 = [], []
        for _ in range(ensayos):
            pares = [(rng.randrange(-(1 << 11), 1 << 11), rng.randrange(-(1 << 15), 1 << 15)) for _ in range(k)]
            exacto = sum(a * b for a, b in pares) / (1 << 15)
            e1.append(MAC.mac_redondeando_cada_uno(pares) - exacto)
            e2.append(MAC.mac(pares)[0] - exacto)
        cada.append(float(np.std(e1)))
        final.append(float(np.std(e2)))
    return np.array(cada), np.array(final)


def seno_saturado(amp=1.3, n=4096, ciclos=37):
    """Seno de amplitud amp (fondo de escala = 1) multiplicado en 04a por una ganancia: Q1.15 · Q4.12 → Q1.15."""
    f = dict(WA=16, FA=15, WB=16, FB=12, WO=16, FO=15)
    x = np.round(32767 * np.sin(2 * np.pi * ciclos * np.arange(n) / n)).astype(int)
    g = int(round(amp * (1 << 12)))
    ideal = x * amp
    sat = np.array([CF.multiplica(int(v), g, CF.CONVERGENTE, 1, **f)[0] for v in x])
    vuelta = np.array([CF.multiplica(int(v), g, CF.CONVERGENTE, 0, **f)[0] for v in x])
    return x, ideal, sat, vuelta


def potencia_error_db(y, ideal):
    """Potencia del error respecto de la de la señal ideal, en dB."""
    return 10 * math.log10(np.mean((y - ideal) ** 2) / np.mean(ideal ** 2))


def dsp_necesarios(w, puerto_a, puerto_b=18):
    """DSP para un producto w × w con signo: el trozo alto con signo y los bajos de (puerto − 1) bits sin signo."""
    return math.ceil((w - 1) / (puerto_a - 1)) * math.ceil((w - 1) / (puerto_b - 1))


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def camino_kria():
    """Retardos del camino crítico de Vivado en el K26 (evidencia/caminos/04a-coma-fija-kria.txt)."""
    t = (REPO / "evidencia" / "caminos" / "04a-coma-fija-kria.txt").read_text(encoding="utf-8")
    alu = re.search(r"DSP_ALU \(Prop\S*\)\s*\n\s*([\d.]+)", t)
    return {"alu_ns": float(alu.group(1)) if alu else None}


def camino_ice40():
    """Retardo total, de lógica y de rutado del camino crítico de nextpnr en la iCE40 (evidencia/caminos/)."""
    t = (REPO / "evidencia" / "caminos" / "04a-coma-fija-ice40.txt").read_text(encoding="utf-8")
    m = re.search(r"([\d.]+) ns logic, ([\d.]+) ns routing", t)
    return float(m.group(1)), float(m.group(2))


def mhz(v):
    return coma(v, 0) + " MHz"


def cifras():
    c = {}
    # complemento a dos y formatos
    c["c2_min16"], c["c2_max16"] = coma(-(1 << 15)), coma((1 << 15) - 1)
    c["c2_ej_bits"], c["c2_ej_val"] = "1011", coma(c2(0b1011, 4))
    for nombre, (m, n) in {"q115": (1, 15), "q412": (4, 12), "q88": (8, 8)}.items():
        lo, hi, q = rango(m, n)
        c[f"{nombre}_min"], c[f"{nombre}_max"] = coma(lo, 0), coma(hi, 6 if n > 10 else 4)
        c[f"{nombre}_q"] = coma(q, 7 if n > 10 else 5)
    c["q115_q_pot"] = pot2(-15)
    # crecimiento
    c["acc_fir64"] = str(bits_acumulador(32, 64))
    c["acc_1024"] = str(bits_acumulador(32, 1024))
    # truncar y redondear con k = 15 (Q2.30 → Q1.15)
    mt, vt = sesgo_truncar(15)
    c["trunc_media_teo"], c["trunc_var_teo"] = coma(mt, 5), coma(vt, 5)
    c["arriba_media_teo"] = coma(sesgo_arriba(15), 6)
    c["trunc_media_k1"] = coma(sesgo_truncar(1)[0], 2)
    c["arriba_media_k1"] = coma(sesgo_arriba(1), 2)
    med = {}
    for m in range(4):
        e = errores(m)
        med[m] = e
        c[f"media_m{m}"] = coma(float(np.mean(e)), 5)
        c[f"var_m{m}"] = coma(float(np.var(e)), 5)
    c["n_errores"] = coma(200_000)
    c["doce"] = coma(1 / 12, 5)
    d = deriva()
    for m in range(4):
        c[f"deriva_m{m}"] = coma(float(d[m][-1]), 0 if abs(d[m][-1]) >= 10 else 1) + " LSB"
    c["n_deriva"] = coma(20_000)
    c["deriva_k2_trunc"] = coma(sesgo_truncar(2)[0], 3)
    c["deriva_k2_arriba"] = coma(sesgo_arriba(2), 3)
    # acumular errores: K = 64
    cada, final = acumular([64], ensayos=400)
    c["acum64_cada"], c["acum64_final"] = coma(cada[0], 2), coma(final[0], 2)
    c["acum64_teo"] = coma(math.sqrt(64 / 12), 2)
    c["raiz12"] = coma(math.sqrt(1 / 12), 2)
    # saturación frente a vuelta
    x, ideal, sat, vuelta = seno_saturado()
    c["sat_err_db"] = coma(potencia_error_db(sat, ideal), 1) + " dB"
    c["vuelta_err_db"] = coma(potencia_error_db(vuelta, ideal), 1) + " dB"
    c["sat_amp"] = "1,3"
    # Booth
    ds = BOOTH.digitos(-57 & 0xFF, 8)
    c["booth_ej"] = ", ".join(coma(v) for v in reversed(ds))
    c["booth_w16_pp"] = str(16 // 2)
    # DSP
    for w in (18, 24, 32):
        c[f"dsp18_w{w}"] = str(dsp_necesarios(w, 18))
        c[f"dsp27_w{w}"] = str(dsp_necesarios(w, 27))
    # síntesis de 04a
    ev = evidencia("04a-coma-fija")["sintesis"]
    for f in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
        r = ev[f]["recursos"]
        c[f"lut_{f}"], c[f"ff_{f}"], c[f"dsp_{f}"] = str(r["lut"]), str(r["ff"]), str(r["dsp"])
        if ev[f].get("fmax_mhz"):
            c[f"fmax_{f}"] = mhz(ev[f]["fmax_mhz"])
    k = ev["kria"]
    c["kria_objetivo"] = f"{k['objetivo_mhz']} MHz"
    c["kria_wns"] = coma(k["wns_ns"], 3) + " ns"
    c["kria_dsp"], c["kria_lut"], c["kria_ff"] = str(k["recursos"]["dsp"]), str(k["recursos"]["lut"]), str(k["recursos"]["ff"])
    alu = camino_kria()["alu_ns"]
    c["kria_alu_ns"] = coma(alu, 3) + " ns" if alu else "a verificar"
    c["efinix_ratio"] = coma(ev["efinix"]["recursos"]["lut"] / max(1, ev["ecp5"]["recursos"]["lut"]), 0)
    sims = evidencia("04a-coma-fija")["simulacion"]
    c["pruebas_04a"] = str(sum(v["pasan"] for v in sims.values()))
    c["latencia"] = str(CF.LATENCIA)
    lo, ru = camino_ice40()
    c["ice40_total_ns"], c["ice40_logica_ns"], c["ice40_rutado_ns"] = (coma(lo + ru, 1) + " ns", coma(lo, 1) + " ns",
                                                                       coma(ru, 1) + " ns")
    eb = evidencia("04-e10-booth")["sintesis"]["ecp5"]["recursos"]
    c["booth_lut_ecp5"], c["booth_ff_ecp5"] = str(eb["lut"]), str(eb["ff"])
    c["booth_fmax_ecp5"] = mhz(evidencia("04-e10-booth")["sintesis"]["ecp5"]["fmax_mhz"])
    em = evidencia("04-e9-mac")["sintesis"]
    c["mac_lut_ecp5"], c["mac_dsp_ecp5"] = str(em["ecp5"]["recursos"]["lut"]), str(em["ecp5"]["recursos"]["dsp"])
    c["mac_kria_dsp"] = str(em["kria"]["recursos"]["dsp"])
    # ejercicios
    c["ej5_q313_min"], c["ej5_q313_max"] = coma(rango(3, 13)[0], 0), coma(rango(3, 13)[1], 6)
    c["ej5_q313_q"] = coma(rango(3, 13)[2], 7)
    c["ej6_bits"] = str(bits_acumulador(16 + 12, 1024))
    m6, v6 = sesgo_truncar(1)
    c["ej2_media_k1"], c["ej2_var_k1"] = coma(m6, 2), coma(v6, 4)
    c["ej6_fino"] = str(3 + 15 + 11)     # Q3.26: |suma| < 4 pide 3 bits enteros; 15 + 11 fraccionarios
    c["ej8_cada"] = coma(math.sqrt(256 / 12), 2)
    c["ej8_final"] = coma(math.sqrt(1 / 12), 2)
    c["ej8_db"] = coma(10 * math.log10(256), 1) + " dB"
    c["ej7_dig"] = ", ".join(coma(v) for v in reversed(BOOTH.digitos(100, 8)))
    c["ej7_dig2"] = ", ".join(coma(v) for v in reversed(BOOTH.digitos(-1 & 0xFF, 8)))
    return c


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
