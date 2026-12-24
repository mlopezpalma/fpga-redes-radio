"""Cifras del capítulo 8 (VHDL): {=cap08.clave}.

Salen de los modelos de hdl/08b-producto-q y hdl/07a-suma-ventana, de la evidencia del banco
(evidencia/08a-suma-ventana-vhdl.json, 08b-producto-q.json), de las trazas de Icarus y GHDL
(evidencia/trazas/08a-arranque-*.json), de la medida de velocidad (evidencia/08a-velocidad.json, la escribe
hdl/08a-suma-ventana-vhdl/velocidad/medir.py) y de Vivado sobre el VHDL (evidencia/08-vivado-vhdl.json, la
escribe hdl/08a-suma-ventana-vhdl/vivado/vhdl_k26.py). Las funciones las usan también figuras/08_*.py.

Uso: python calculos/cap08.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import re
import sys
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


PROD = _modelo("08b-producto-q")


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- redondeo
def arriba(p, d):
    return (p + (1 << (d - 1))) >> d


def sesgo(redondeo, d, w=8):
    """Error medio, en LSB de salida, al quitar d bits a todos los enteros de w + d bits."""
    p = np.arange(-(1 << (w + d - 1)), 1 << (w + d - 1))
    q = np.array([redondeo(int(v), d) for v in p])
    return float(np.mean(q - p / 2 ** d))


# ---------------------------------------------------------------- velocidad
def ajuste(n, t):
    """t = t0 + c·n por mínimos cuadrados con error relativo (pesos 1/t); devuelve (t0 en s, c en µs/ciclo)."""
    t = np.array(t, float)
    c, t0 = np.polyfit(np.array(n, float), t, 1, w=1 / t)
    return t0, c * 1e6


# ---------------------------------------------------------------- líneas de código
def lineas(ruta, comentario):
    """Líneas con código (sin vacías ni solo comentario)."""
    t = (REPO / ruta).read_text(encoding="utf-8").splitlines()
    return sum(1 for l in t if l.strip() and not l.strip().startswith(comentario))


def primera_definida(sim, senal="y"):
    d = json.loads((REPO / "evidencia" / "trazas" / f"08a-arranque-{sim}.json").read_text())
    return next(k for k, v in enumerate(d["datos"][senal]) if v is not None), d["crudo"][senal][0]


def cifras():
    r = {}
    # rangos
    r["max_s4"], r["min_s4"] = "7", "−8"
    r["int_max"] = coma(2 ** 31 - 1)   # integer'high en GHDL 1.0 (comprobado con un report)
    r["int_min"] = coma(-2 ** 31)
    # producto Q1.15 de 08b
    M = 1 << 15
    r["sat_q15"] = coma(PROD.producto(-M, -M))
    r["empates"] = ", ".join(coma(PROD.producto(a, M >> 1)) for a in (1, 3, -1, -3))
    r["max_prod_16"] = coma(2 ** 30)
    r["max_prod_16_hex"] = "0x40000000"
    r["max_otro_16"] = coma((2 ** 15 - 1) * 2 ** 15)
    # sesgos al quitar d bits
    for nom, f in (("trunca", PROD.trunca), ("arriba", arriba), ("par", PROD.redondea_par)):
        r[f"sesgo_{nom}_4"] = coma(sesgo(f, 4), 4) + " LSB"
        r[f"sesgo_{nom}_1"] = coma(sesgo(f, 1), 4) + " LSB"
    # trazas: primer ciclo con y definida en cada simulador
    for sim in ("icarus", "ghdl"):
        k, crudo = primera_definida(sim)
        r[f"def_{sim}"] = str(k)
        r[f"crudo_{sim}"] = crudo[0]
    # velocidad
    v = evidencia("08a-velocidad")
    for sim in ("ghdl", "icarus"):
        t0, c = ajuste(v["ciclos"], v[sim])
        r[f"t0_{sim}"] = coma(t0, 2) + " s"
        r[f"c_{sim}"] = coma(c, 1) + " µs"
        r[f"t1m_{sim}"] = coma(v[sim][-1], 1) + " s"
        r[f"t0ms_{sim}"] = coma(t0 * 1e3, 0) + " ms"
        r[f"t100_{sim}"] = coma(v[sim][0] * 1e3, 0) + " ms"
        # ejercicio 7: un segundo a 27 MHz, ciclos en un minuto y umbral del 10 %
        r[f"ej7_seg_{sim}"] = coma(t0 + c * 1e-6 * 27e6, 0) + " s"
        r[f"ej7_min_{sim}"] = coma(int((60 - t0) / (c * 1e-6)))
        r[f"ej7_n10_{sim}"] = coma(int(round(9 * t0 / (c * 1e-6), -2)))
    r["ratio_vel"] = coma(ajuste(v["ciclos"], v["ghdl"])[1] / ajuste(v["ciclos"], v["icarus"])[1], 1)
    r["chk_1m"] = v["chk_ghdl"][-1]
    # simulación del banco cocotb
    ev = evidencia("08a-suma-ventana-vhdl")["simulacion"]
    r["pruebas_08a"] = str(sum(x["pasan"] for k, x in ev.items() if k.endswith("/ghdl")))
    for sim in ("icarus", "ghdl"):
        r[f"cocotb_{sim}"] = coma(sum(x["segundos"] for k, x in ev.items() if k.endswith(sim)), 1) + " s"
    ev = evidencia("08b-producto-q")["simulacion"]
    r["pruebas_08b"] = str(sum(x["pasan"] for k, x in ev.items() if k.endswith("/ghdl")))
    # ejercicios 5, 6 y 8
    r["ej5_s"] = f"de {coma(-2 ** 11)} a {coma(2 ** 11 - 1)}"
    r["ej5_u"] = f"de 0 a {coma(2 ** 12 - 1)}"
    k = 0xC00 - (1 << 12)
    r["ej5_k"] = coma(k)
    r["ej5_x"] = coma(k * 2.0 ** -8, 1)
    r["ej5_bits"] = str(12 + 3)
    la, ra, lb, rb = 3, -12, 0, -15          # reglas de fixed_pkg ({eq:reglas})
    sh, sl, ph, pl = max(la, lb) + 1, min(ra, rb), la + lb + 1, ra + rb
    r["ej6_suma"] = f"({sh} downto {coma(sl)})"
    r["ej6_prod"] = f"({ph} downto {coma(pl)})"
    r["ej6_bits_suma"] = str(sh - sl + 1)
    r["ej6_bits_prod"] = str(ph - pl + 1)
    r["ej8_exacta"] = str(5 + 6)
    r["ej8_vuelta"] = coma((5 + 6 + 8) % 16 - 8)
    # líneas de código
    r["lin_sv"] = str(lineas("hdl/07a-suma-ventana/rtl/suma_ventana.sv", "//"))
    r["lin_vhd"] = str(lineas("hdl/08a-suma-ventana-vhdl/rtl/suma_ventana.vhd", "--")
                       + lineas("hdl/08a-suma-ventana-vhdl/rtl/suma_ventana_pkg.vhd", "--"))
    r["lin_pv"] = str(lineas("hdl/08b-producto-q/rtl/producto_q.v", "//"))
    r["lin_pvhd"] = str(lineas("hdl/08b-producto-q/rtl/producto_q.vhd", "--"))
    # síntesis: Verilog en todas las familias (banco) y VHDL en Vivado
    for d, nom in (("08a-suma-ventana-vhdl", "a"), ("08b-producto-q", "b")):
        s = evidencia(d)["sintesis"]
        for fam, x in s.items():
            if "recursos" in x:
                for rec, val in x["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(val) if isinstance(val, int) else coma(val, 1)
            if x.get("fmax_mhz") and fam != "kria":
                r[f"fmax_{nom}_{fam}"] = coma(x["fmax_mhz"], 0) + " MHz"
            if fam == "kria" and "wns_ns" in x:
                r[f"wns_{nom}_kria"] = coma(x["wns_ns"], 3) + " ns"
                r[f"objetivo_{nom}_kria"] = coma(x["objetivo_mhz"]) + " MHz"
    vv = evidencia("08-vivado-vhdl")
    for d, nom in (("08a-suma-ventana-vhdl", "a"), ("08b-producto-q", "b")):
        x = vv[d]
        for rec, val in x["recursos"].items():
            r[f"{rec}_{nom}_vhdl"] = coma(val) if isinstance(val, int) else coma(val, 1)
        r[f"wns_{nom}_vhdl"] = coma(x["wns_ns"], 3) + " ns"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
