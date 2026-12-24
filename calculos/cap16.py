"""Cifras del capítulo 16 (Gowin, Efinix, Microchip y los demás): {=cap16.clave}.

Todo sale de aquí: del modelo de hdl/16a-correlador, de la evidencia del banco (evidencia/16a-correlador.json y la
de las soluciones) y de los experimentos de hdl/16a-correlador/placas/construir.py (evidencia/16a-placas.json,
16a-bits.json y 16a-rent.json). Las funciones las usan también figuras/16_graficas.py y figuras/16_figuras.py.

Uso: python calculos/cap16.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
EVID = REPO / "evidencia"


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo16", REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


COR = _modelo("hdl/16a-correlador")


def ev(nombre):
    return json.loads((EVID / f"{nombre}.json").read_text(encoding="utf-8"))


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def sci(v):
    m, e = f"{v:.1e}".split("e")
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    return m.replace(".", ",") + " · 10" + str(int(e)).translate(sup)


# ---------------------------------------------------------------- correlador
def energia():
    return sum(c * c for c in COR.coeficientes())


def ruido_lfsr(bloques=1023):
    """Sumas de bloques consecutivos con el ruido del LFSR de la placa (el LFSR tiene periodo 2^16 − 1)."""
    xs = COR.lfsr8(bloques * COR.N)
    return np.array(COR.bloques(xs)), np.array(xs)


def periodo_lfsr():
    s0 = s = 0xACE1
    for n in range(1, 1 << 17):
        lsb = s & 1
        s >>= 1
        if lsb:
            s ^= 0xB400
        if s == s0:
            return n


# ---------------------------------------------------------------- bitstreams
def arranque_s(bits, f_hz, w=1):
    return bits / (w * f_hz)


def distancias():
    d = ev("16a-bits")
    filas = []
    for c in d["cambios"]:
        P = c["posiciones"]
        ini, fin = d["lineas_cabecera"], d["lineas_cabecera"] + d["tramas"]
        en_tramas = [p for p in P if ini <= p[0] < fin]
        dato = [p for p in en_tramas if p[1] < d["bits_trama"] - 64]     # la trama acaba en CRC-16 y relleno
        crc = [p for p in en_tramas if p not in dato]
        cola = [p for p in P if p not in en_tramas]                          # la línea de cola: la suma
        filas.append({"bit": c["bit_init"], "dato": dato, "crc": crc, "cola": cola, "total": c["distancia"]})
    return d, filas


def main():
    r = {}
    c = COR.coeficientes()
    E = energia()
    yr, xs = ruido_lfsr()
    sx = float(np.std(xs))
    sy_teo = sx * math.sqrt(E)
    r.update({
        "N": str(COR.N), "B": str(COR.B), "W": str(COR.W), "A": str(COR.A),
        "c_ej": ", ".join(coma(v) for v in c[:6]),
        "energia": coma(E), "umbral": coma(E // 2),
        "suma_abs_128": coma(sum(abs(v) for v in c) * 128), "cota_w": coma(2 ** (COR.W - 1)),
        "sx": coma(sx, 1), "sx_unif": coma(math.sqrt((256 ** 2 - 1) / 12), 1),
        "sy_teo": coma(sy_teo, 0), "sy_med": coma(float(np.std(yr)), 0),
        "ruido_max": coma(int(np.max(np.abs(yr)))), "bloques_ruido": coma(len(yr)),
        "margen": coma(E / sy_teo, 1), "margen_umbral": coma(E / 2 / sy_teo, 1),
        "ganancia_db": coma(10 * math.log10(COR.N), 1),
        "periodo_lfsr": coma(periodo_lfsr()),
        "pfa": sci(0.5 * math.erfc(E / 2 / sy_teo / math.sqrt(2))),
    })
    # la placa: 27 MHz, un bloque cada N ciclos, LED de latido en el bit 24
    r["t_bloque"] = coma(COR.N / 27e6 * 1e6, 2) + " µs"
    r["bloques_s"] = coma(27e6 / COR.N / 1e3, 0) + " mil"
    r["latido"] = coma(2 ** 25 / 27e6, 2) + " s"

    # síntesis del banco
    s = ev("16a-correlador")["sintesis"]
    for f in ("ice40", "ecp5", "gowin", "xilinx", "intel", "efinix", "gatemate", "nexus"):
        for k in ("lut", "ff", "acarreo", "bram", "dsp"):
            r[f"{k}_{f}"] = coma(int(s[f]["recursos"][k]))
    r["fmax_ecp5"] = coma(s["ecp5"]["fmax_mhz"], 0) + " MHz"
    k = s["kria"]
    r.update({"lut_kria": coma(k["recursos"]["lut"]), "ff_kria": coma(k["recursos"]["ff"]),
              "dsp_kria": coma(k["recursos"]["dsp"]), "obj_kria": f"{k['objetivo_mhz']} MHz",
              "wns_kria": coma(k["wns_ns"], 3) + " ns"})
    r["efinix_ratio"] = coma(s["efinix"]["recursos"]["lut"] / s["ecp5"]["recursos"]["lut"], 1)
    cel = s["gowin"]["celdas"]
    r["gowin_mux"] = coma(cel.get("MUX2_LUT5", 0) + cel.get("MUX2_LUT6", 0) + cel.get("MUX2_LUT7", 0))
    r["gowin_ffe"] = coma(sum(v for t, v in cel.items() if t.startswith("DFF") and "E" in t[3:]))
    r["rom_bits"] = coma(COR.N * COR.B)
    for sol, nom in (("16-e8-correlador-umbral", "e8"), ("16-e9-correlador-binario", "e9")):
        try:
            ss = ev(sol)["sintesis"]
            for f in ("ecp5", "gowin", "efinix", "ice40"):
                r[f"{nom}_lut_{f}"] = coma(int(ss[f]["recursos"]["lut"]))
                r[f"{nom}_dsp_{f}"] = coma(int(ss[f]["recursos"]["dsp"]))
            r[f"{nom}_fmax_ecp5"] = coma(ss["ecp5"]["fmax_mhz"], 0) + " MHz"
            if "kria" in ss:
                r[f"{nom}_lut_kria"] = coma(ss["kria"]["recursos"]["lut"])
        except (FileNotFoundError, KeyError):
            pass

    # bitstreams de las Tang Nano
    pl = ev("16a-placas")
    for n, corto in (("tang_nano_9k", "9k"), ("tang_nano_20k", "20k")):
        p = pl[n]
        bits = p["bits_configuracion"]
        u = p["uso"]
        r.update({
            f"tramas_{corto}": coma(p["tramas"]), f"bits_trama_{corto}": coma(p["bits_trama"]),
            f"bits_{corto}": coma(bits), f"mbit_{corto}": coma(bits / 1e6, 2) + " Mbit",
            f"lut_{corto}": coma(u["LUT4"]["used"]), f"lut_total_{corto}": coma(u["LUT4"]["available"]),
            f"ff_{corto}": coma(u["DFF"]["used"]), f"alu_{corto}": coma(u["ALU"]["used"]),
            f"mult_{corto}": coma(u["MULT9X9"]["used"]),
            f"ocupa_{corto}": coma(100 * u["LUT4"]["used"] / u["LUT4"]["available"], 1) + " %",
            f"bits_por_lut_{corto}": coma(round(bits / u["LUT4"]["available"])),
            f"seg_{corto}": coma(sum(p["segundos"].values()), 1) + " s",
            f"t1_10_{corto}": coma(arranque_s(bits, 10e6) * 1e3, 0) + " ms",
            f"t4_50_{corto}": coma(arranque_s(bits, 50e6, 4) * 1e3, 1) + " ms",
        })
    r["frac_lut_20k"] = coma(100 * 16 / (pl["tang_nano_20k"]["bits_configuracion"]
                                        / pl["tang_nano_20k"]["uso"]["LUT4"]["available"]), 0) + " %"
    r["umbral_placa"] = coma(pl["tang_nano_20k"]["umbral"])

    # una LUT4 en el bitstream
    d, filas = distancias()
    tot = [f["total"] for f in filas]
    r.update({"lut_sitio": d["colocacion_base"][0], "bits_tramas_lut": " y ".join(
        str(t - d["lineas_cabecera"]) for t in sorted({p[0] for f in filas for p in f["dato"]})),
        "tramas_lut9k": coma(d["tramas"]), "cabecera_lut9k": str(d["lineas_cabecera"]),
        "crc_cols": f"{d['bits_trama'] - 64}–{d['bits_trama'] - 49}",
        "bits_cols_lut": f"{min(p[1] for f in filas for p in f['dato'])}–{max(p[1] for f in filas for p in f['dato'])}",
        "dist_min": str(min(tot)), "dist_max": str(max(tot)), "dist_media": coma(float(np.mean(tot)), 1),
        "crc_min": str(min(len(f["crc"]) for f in filas)), "crc_max": str(max(len(f["crc"]) for f in filas)),
        "cola_min": str(min(len(f["cola"]) for f in filas)), "cola_max": str(max(len(f["cola"]) for f in filas)),
        "crc_iguales": str(sum(1 for a, b in zip(filas[0::2], filas[1::2])
                               if sorted(p[1] for p in a["crc"]) == sorted(p[1] for p in b["crc"]))),
        "experimentos_lut": str(len(filas) + 1)})

    # regla de Rent
    rt = ev("16a-rent")["disenos"]
    for n, v in rt.items():
        cl = n.split("-")[0]
        r[f"rent_p_{cl}"] = coma(v["p"], 2)
        r[f"rent_t_{cl}"] = coma(v["t"], 1)
        r[f"rent_g_{cl}"] = coma(v["celdas"])
    ps = [v["p"] for n, v in rt.items() if v["celdas"] > 300]
    r["rent_p_min"], r["rent_p_max"] = coma(min(ps), 2), coma(max(ps), 2)
    r["donath_100"] = coma(100 ** (0.75 - 0.5), 2)
    r["donath_100_p6"] = coma(100 ** (0.6 - 0.5), 2)
    # ejercicios
    pl20 = pl["tang_nano_20k"]["bits_configuracion"]
    for f in (10, 30, 60):
        r[f"ej6_t1_{f}"] = coma(arranque_s(pl20, f * 1e6) * 1e3, 1) + " ms"
    t4 = arranque_s(pl20, 60e6, 4)
    r["ej6_t4_60"] = coma(t4 * 1e3, 1) + " ms"
    r["ej6_frac_t0"] = coma(100 * 0.010 / (t4 + 0.010), 0) + " %"
    for n, corto in (("tang_nano_9k", "9k"), ("tang_nano_20k", "20k")):
        bpl = pl[n]["bits_configuracion"] / pl[n]["uso"]["LUT4"]["available"]
        r[f"ej7_frac_{corto}"] = coma(100 * 16 / bpl, 1) + " %"
        if corto == "20k":
            r["ej7_rutado_20k"] = coma(round(bpl - 16))
            r["ej7_lut6"] = coma(100 * 64 / (64 + bpl - 16), 0) + " %"
    r["ej10_g256"] = coma(10 * math.log10(256 / 64), 2) + " dB"
    # Q⁻¹(10⁻⁹) por bisección con erfc
    lo, hi = 0.0, 10.0
    for _ in range(80):
        m = (lo + hi) / 2
        lo, hi = (m, hi) if 0.5 * math.erfc(m / math.sqrt(2)) > 1e-9 else (lo, m)
    r["ej10_qinv"] = coma(lo, 2)
    r["ej10_umbral"] = coma(lo * sy_teo, 0)
    r["ej10_umbral_e"] = coma(lo * sy_teo / E, 2)
    sa = sum(abs(v) for v in c)
    r["ej9_suma_abs"] = coma(sa)
    r["ej9_perdida_db"] = coma(10 * math.log10(sa ** 2 / (COR.N * E)), 2) + " dB"
    r["ej9_w"] = str(COR.B + COR.LN + 1)
    r["ej10_margen"] = r["margen"]
    for d, v in ev("16a-rent").get("ejercicio", {}).items():
        cl = d.split("-")[0]
        r[f"rent_p_{cl}"] = coma(v["p"], 2)
        r[f"rent_t_{cl}"] = coma(v["t"], 1)
        r[f"rent_g_{cl}"] = coma(v["celdas"])
    print(json.dumps(r, ensure_ascii=False, indent=0))
    return r


if __name__ == "__main__":
    main()
