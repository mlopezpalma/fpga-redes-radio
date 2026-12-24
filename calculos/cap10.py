"""Cifras del capítulo 10 (HDL desde Python y Scala): {=cap10.clave}.

Salen de hdl/10a-ordenacion/redes.py (las redes), de la evidencia del banco
(evidencia/10?-*.json, 10a-barrido.json y las trazas) y de contar líneas en los
ficheros del repositorio. Las funciones las usan también figuras/10_*.py.

Uso: python calculos/cap10.py  → JSON {clave: "texto con coma decimal"}.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "hdl" / "10a-ordenacion"))
import redes  # noqa: E402

EV = REPO / "evidencia"
DISENOS = {"amaranth": "10a-ordenacion", "myhdl": "10b-ordenacion-myhdl",
           "spinal": "10c-ordenacion-spinal", "chisel": "10d-ordenacion-chisel"}
FUENTES = {   # lo que escribe la persona, y lo que sale del generador
    "amaranth": (["hdl/10a-ordenacion/generador.py", "hdl/10a-ordenacion/redes.py"],
                 "hdl/10a-ordenacion/rtl/ordenacion.v"),
    "myhdl": (["hdl/10b-ordenacion-myhdl/generador.py", "hdl/10a-ordenacion/redes.py"],
              "hdl/10b-ordenacion-myhdl/rtl/ordenacion.v"),
    "spinal": (["hdl/10c-ordenacion-spinal/scala/Ordenacion.scala"],
               "hdl/10c-ordenacion-spinal/rtl/ordenacion.v"),
    "chisel": (["hdl/10d-ordenacion-chisel/scala/Ordenacion.scala"],
               "hdl/10d-ordenacion-chisel/rtl/ordenacion.sv"),
}
NOMBRE = {"amaranth": "Amaranth", "myhdl": "MyHDL", "spinal": "SpinalHDL",
          "chisel": "Chisel"}
REDES = ("transposicion", "bitonica", "par_impar")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def cientifico(v, dec=2):
    e = int(math.floor(math.log10(v)))
    m = v / 10 ** e
    sup = str(e).translate(str.maketrans("0123456789-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁻"))
    return f"{coma(m, dec)}·10{sup}"


# ---------------------------------------------------------------- teoría
def c_bitonica(n):
    l = math.log2(n)
    return n / 4 * l * (l + 1)


def c_par_impar(n):
    l = math.log2(n)
    return n / 4 * l * (l - 1) + n - 1


def c_transposicion(n):
    return n * (n - 1) / 2


def profundidad(n):
    l = math.log2(n)
    return l * (l + 1) / 2


def cota(n):
    """Cota de la información: ⌈log₂ N!⌉ comparadores."""
    return math.ceil(math.lgamma(n + 1) / math.log(2))


def contar(red, n):
    c = redes.REDES[red](n)
    return len(c), len(redes.capas(c, n))


# ---------------------------------------------------------------- evidencia
def evidencia(d):
    f = EV / f"{d}.json"
    return json.loads(f.read_text()) if f.exists() else {}


def barrido():
    f = EV / "10a-barrido.json"
    return json.loads(f.read_text()) if f.exists() else {}


def lineas(ruta):
    """Líneas con código: sin vacías ni comentarios de línea completa."""
    n = 0
    for l in (REPO / ruta).read_text(encoding="utf-8").splitlines():
        t = l.strip()
        if t and not t.startswith(("#", "//", "--", "/*", "*", '"""')):
            n += 1
    return n


def ajuste_lineas():
    """L ≈ α·C + β·N·D + γ con los puntos del barrido (mínimos cuadrados)."""
    b = barrido()
    filas, y = [], []
    for red in REDES:
        for n in (4, 8, 16, 32):
            r = b.get(f"{red}-N{n}")
            if r and "lineas_amaranth" in r:
                c, d = contar(red, n)
                filas.append([c, n * d, 1])
                y.append(r["lineas_amaranth"])
    if len(y) < 4:
        return None
    coef, *_ = np.linalg.lstsq(np.array(filas, float), np.array(y, float), rcond=None)
    pred = np.array(filas, float) @ coef
    return coef, float(np.max(np.abs(pred - y) / np.array(y)))


def traza(nombre):
    f = EV / "trazas" / f"{nombre}.json"
    return json.loads(f.read_text()) if f.exists() else None


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    N, W = 8, 8
    for red in REDES:
        c, d = contar(red, N)
        r[f"c8_{red}"] = coma(c)
        r[f"d8_{red}"] = coma(d)
    r["cota8"] = coma(cota(8))
    r["ratio_8"] = coma(contar("par_impar", 8)[0] / contar("bitonica", 8)[0], 2)
    r["ahorro_8"] = coma(100 * (1 - contar("par_impar", 8)[0] / contar("bitonica", 8)[0]),
                         0) + " %"
    for n in (16, 32, 1024):
        r[f"cb_{n}"] = coma(int(c_bitonica(n)))
        r[f"coe_{n}"] = coma(int(c_par_impar(n)))
        r[f"ct_{n}"] = coma(int(c_transposicion(n)))
        r[f"d_{n}"] = coma(int(profundidad(n)))
        r[f"cota_{n}"] = coma(cota(n))
    r["ahorro_1024"] = coma(100 * (1 - c_par_impar(1024) / c_bitonica(1024)), 1) + " %"
    r["sobre_cota_1024"] = coma(c_par_impar(1024) / cota(1024), 2)
    r["t_sobre_oe_1024"] = coma(c_transposicion(1024) / c_par_impar(1024), 0)
    # principio 0-1
    r["binarias8"] = coma(2 ** 8)
    r["perm8"] = coma(math.factorial(8))
    r["todas8"] = cientifico(2.0 ** (N * W))
    r["binarias16"] = coma(2 ** 16)
    r["perm16"] = cientifico(float(math.factorial(16)))
    r["todas16"] = cientifico(2.0 ** (16 * 8))
    # los años que tardaría la prueba exhaustiva a 100 millones de vectores/s
    r["anos_todas8"] = coma(2.0 ** 64 / 1e8 / 3.156e7, 0)
    # puente con el hardware (N = 8, W = 8, par_impar)
    c, d = contar("par_impar", N)
    r["ff_teo"] = coma(d * (N * W + 1))
    r["lut_teo"] = coma(2 * W * c)
    r["acarreo_teo"] = coma(c * W // 2)
    r["latencia"] = coma(d)
    for k, dis in DISENOS.items():
        ev = evidencia(dis)
        s = ev.get("sintesis", {})
        for fam in ("ecp5", "ice40", "kria", "xilinx", "gowin"):
            if fam in s and "recursos" in s[fam]:
                rr = s[fam]["recursos"]
                for rec in ("lut", "ff", "acarreo"):
                    r[f"{rec}_{fam}_{k}"] = coma(int(rr[rec]))
                if s[fam].get("fmax_mhz") and fam != "gowin":
                    r[f"fmax_{fam}_{k}"] = coma(s[fam]["fmax_mhz"], 0) + " MHz"
            if fam == "kria" and fam in s:
                r[f"objetivo_kria_{k}"] = coma(s[fam].get("objetivo_mhz", 0)) + " MHz"
                r[f"wns_kria_{k}"] = coma(s[fam].get("wns_ns", 0), 3) + " ns"
        cel = s.get("xilinx", {}).get("celdas", {})
        r[f"srl_xilinx_{k}"] = coma(int(cel.get("SRL16E", 0)))
        sims = ev.get("simulacion", {})
        r[f"pruebas_{k}"] = coma(sum(v["pasan"] for v in sims.values()))
    e = evidencia("10a-ordenacion").get("sintesis", {}).get("ecp5", {})
    if e.get("fmax_mhz"):
        f = e["fmax_mhz"]
        r["caudal_ecp5"] = coma(f, 0) + " millones de vectores por segundo"
        r["latencia_ns_ecp5"] = coma(d / f * 1e3, 1) + " ns"
        r["numeros_s_ecp5"] = cientifico(f * 1e6 * N)
    # barrido
    b = barrido()
    for red in REDES:
        x = b.get(f"{red}-N32", {})
        if "ecp5" in x:
            r[f"lut32_{red}"] = coma(int(x["ecp5"]["recursos"]["lut"]))
            r[f"ff32_{red}"] = coma(int(x["ecp5"]["recursos"]["ff"]))
            r[f"fmax32_{red}"] = coma(x["ecp5"]["fmax_mhz"], 0) + " MHz"
        if "kria" in x and x["kria"].get("fmax_mhz"):
            r[f"kria32_{red}"] = coma(x["kria"]["fmax_mhz"], 0) + " MHz"
            r[f"kria32_lut_{red}"] = coma(int(x["kria"]["recursos"]["lut"]))
    fm = [v["ecp5"]["fmax_mhz"] for v in b.values() if v.get("ecp5", {}).get("fmax_mhz")]
    if fm:
        r["fmax_min_barrido"] = coma(min(fm), 0) + " MHz"
        r["fmax_max_barrido"] = coma(max(fm), 0) + " MHz"
    # exactitud de las fórmulas de recursos en el barrido (ECP5)
    exactas = total = 0
    for red in REDES:
        for n in (4, 8, 16, 32):
            x = b.get(f"{red}-N{n}", {}).get("ecp5")
            if x:
                c, d = contar(red, n)
                rr = x["recursos"]
                total += 1
                exactas += (rr["ff"] == d * (n * 8 + 1) and rr["lut"] == 16 * c
                            and rr["acarreo"] == 4 * c)
    r["formulas_exactas"] = f"{exactas} de {total}"
    aj = ajuste_lineas()
    if aj:
        (al, be, ga), err = aj
        r["alfa"], r["beta"], r["gamma"] = coma(al, 1), coma(be, 2), coma(ga, 0)
        r["err_ajuste"] = coma(100 * err, 1) + " %"
    if "par_impar-N32" in b:
        r["lineas32"] = coma(b["par_impar-N32"].get("lineas_amaranth", 0))
        if "lineas_myhdl" in b["par_impar-N32"]:
            r["lineas32_myhdl"] = coma(b["par_impar-N32"]["lineas_myhdl"])
            r["lineas32_vhdl"] = coma(b["par_impar-N32"]["lineas_myhdl_vhdl"])
    # líneas de cada lenguaje
    for k, (src, gen) in FUENTES.items():
        r[f"lin_fuente_{k}"] = coma(sum(lineas(f) for f in src))
        r[f"lin_gen_{k}"] = coma(lineas(gen))
    r["lin_redes"] = coma(lineas("hdl/10a-ordenacion/redes.py"))
    r["lin_gen_vhdl"] = coma(lineas("hdl/10b-ordenacion-myhdl/rtl/ordenacion.vhd"))
    r["lin_tb"] = coma(lineas("hdl/10a-ordenacion/tb/test_ordenacion.py"))
    # las cuatro trazas, ciclo a ciclo
    tr = {k: traza(d) for k, d in DISENOS.items()}
    if all(tr.values()):
        ref = tr["amaranth"]["datos"]
        iguales = all(t["datos"] == ref for t in tr.values())
        r["trazas_iguales"] = "idénticas" if iguales else "distintas"
    # poda: mediana y máximo
    for n in (8, 32):
        for red in ("par_impar", "bitonica"):
            lista = redes.REDES[red](n)
            u, m = redes.cono(lista, [n // 2])
            r[f"med{n}_{red}"], r[f"med{n}_{red}_medios"] = coma(u), coma(m)
            u, m = redes.cono(lista, [n - 1])
            r[f"max{n}_{red}"] = coma(u)
    # ejercicios (soluciones/10.md)
    n, w = 16, 12
    c16, d16 = contar("par_impar", n)
    r["ej5_c"], r["ej5_d"] = coma(c16), coma(d16)
    r["ej5_ff"] = coma(d16 * (n * w + 1))
    r["ej5_lut"] = coma(2 * w * c16)
    r["ej5_ccu"] = coma(w // 2 * c16)
    r["ej5_caudal"] = cientifico(230e6)
    r["ej5_lat"] = coma(d16 / 230e6 * 1e9, 1) + " ns"
    for v, nombre in ((1e4, "lento"), (1e8, "rapido")):
        r[f"ej6_bin_{nombre}"] = (coma(2 ** 16 / v, 2) + " s" if v < 1e5
                                  else coma(2 ** 16 / v * 1e3, 2) + " ms")
        r[f"ej6_perm_{nombre}"] = (coma(math.factorial(16) / v / 3.156e7, 1) + " años"
                                   if v < 1e5 else
                                   coma(math.factorial(16) / v / 3600, 1) + " horas")
        r[f"ej6_todas_{nombre}"] = cientifico(2.0 ** 128 / v / 3.156e7) + " años"
    fe = evidencia("10a-ordenacion").get("sintesis", {}).get("ecp5", {}).get("fmax_mhz")
    if fe:
        r["ej7_fmax"] = coma(fe / 2, 0) + " MHz"
    r["ej7_lat"] = coma(-(-6 // 2))
    r["ej7_ff_menos"] = coma(3 * (8 * 8 + 1))
    aj = ajuste_lineas()
    if aj:
        (al, be, ga), _ = aj
        c64, d64 = contar("par_impar", 64)
        r["ej8_c"], r["ej8_d"] = coma(c64), coma(d64)
        r["ej8_lineas"] = coma(int(round(al * c64 + be * 64 * d64 + ga)))
        r["ej8_parte_c"] = coma(int(round(al * c64)))
        r["ej8_parte_nd"] = coma(int(round(be * 64 * d64)))
    for sol, k in (("10-e9-cada-dos-capas", "e9"), ("10-e10-con-signo", "e10")):
        s = evidencia(sol).get("sintesis", {})
        for fam in ("ecp5", "kria"):
            if s.get(fam, {}).get("recursos"):
                rr = s[fam]["recursos"]
                r[f"{k}_lut_{fam}"] = coma(int(rr["lut"]))
                r[f"{k}_ff_{fam}"] = coma(int(rr["ff"]))
                if s[fam].get("fmax_mhz"):
                    r[f"{k}_fmax_{fam}"] = coma(s[fam]["fmax_mhz"], 0) + " MHz"
        r[f"{k}_pruebas"] = coma(sum(v["pasan"] for v in evidencia(sol).get(
            "simulacion", {}).values()))
    fm4 = [evidencia(d).get("sintesis", {}).get("ecp5", {}).get("fmax_mhz")
           for d in DISENOS.values()]
    fm4 = [f for f in fm4 if f]
    if fm4:
        r["fmax4_min"] = coma(min(fm4), 0) + " MHz"
        r["fmax4_max"] = coma(max(fm4), 0) + " MHz"
    return r


if __name__ == "__main__":
    print(json.dumps(cifras(), ensure_ascii=False, indent=1))
