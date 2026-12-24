"""Cifras del capítulo 7 (Verilog y SystemVerilog): {=cap07.clave}.

Todo sale de aquí: de los modelos de hdl/07a-suma-ventana y hdl/07b-bloqueante, de la evidencia del banco
(evidencia/07a-suma-ventana.json, 07b-bloqueante.json), del barrido de 07a (evidencia/07a-barrido.json,
hdl/07a-suma-ventana/barrido.py), de los experimentos de 07b (evidencia/07b-experimentos.json) y de las trazas.
Las funciones de este módulo las usan también figuras/07_graficas.py y figuras/07_figuras.py.

Uso: python calculos/cap07.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
W0, N0 = 12, 8          # parámetros por defecto de 07a


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


SUMA = _modelo("07a-suma-ventana")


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


def traza(nombre):
    return json.loads((REPO / "evidencia" / "trazas" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- fórmulas de la teoría
def niveles(N):
    return (N - 1).bit_length()


def bits_salida(W, N):
    return W + niveles(N)


def profundidad(N, arq):
    """Sumadores en el camino más largo entre dos registros."""
    return {0: N - 1, 1: niveles(N), 2: 1}[arq]


def bits_sumador(W, N, arq):
    """Bits de sumador completo: cadena (N-1)(W+L); árbol (H-1)W + 2H - L - 2."""
    L = niveles(N)
    H = 1 << L
    if arq == 0:
        return (N - 1) * (W + L)
    return (H - 1) * W + 2 * H - L - 2


def biestables(W, N, arq):
    """Registro de entrada, validez, registros del árbol (ARQ 2) y salida."""
    L = niveles(N)
    H = 1 << L
    f = N * W + 1 + (W + L) + 1
    if arq == 2:
        f += bits_sumador(W, N, 2) + L
    return f


def respuesta(f, N):
    """|H(f)| de la suma de N muestras, f en ciclos por muestra."""
    f = np.asarray(f, dtype=float)
    num = np.sin(np.pi * N * f)
    den = np.sin(np.pi * f)
    with np.errstate(invalid="ignore", divide="ignore"):
        h = np.where(np.abs(den) < 1e-12, N, num / den)
    return np.abs(h)


def lobulo_lateral(N):
    f = np.linspace(1.0 / N, 0.5, 200001)
    return 20 * math.log10(respuesta(f, N).max() / N)


def barrido():
    p = REPO / "evidencia" / "07a-barrido.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    L = niveles(N0)
    r["L"] = str(L)
    r["wy"] = str(bits_salida(W0, N0))
    r["max_suma"] = coma(N0 * 2 ** (W0 - 1))
    r["min_suma"] = coma(-N0 * 2 ** (W0 - 1))
    r["max_pos"] = coma(N0 * (2 ** (W0 - 1) - 1))
    for d, nom in (("07-e8-suma-recursiva", "e8"), ("07-e9-media", "e9")):
        es = evidencia(d)["sintesis"]
        for fam in ("ecp5", "kria", "ice40"):
            for rec in ("lut", "ff", "acarreo"):
                if rec in es.get(fam, {}).get("recursos", {}):
                    r[f"{nom}_{rec}_{fam}"] = coma(int(es[fam]["recursos"][rec]))
    r["max_bits"] = coma(math.log2(N0 * 2 ** (W0 - 1)), 0)
    r["bits_cadena"] = str(bits_sumador(W0, N0, 0))
    r["bits_arbol"] = str(bits_sumador(W0, N0, 1))
    r["bits_cadena_32"] = str(bits_sumador(W0, 32, 0))
    r["bits_arbol_32"] = str(bits_sumador(W0, 32, 1))
    r["ff_teo"] = str(biestables(W0, N0, 2))
    r["ff_teo_1"] = str(biestables(W0, N0, 1))
    r["ff_registro"] = str(N0 * W0)
    r["ff_arbol"] = str(bits_sumador(W0, N0, 2) + L)
    r["lat_seg"] = str(SUMA.latencia(N0, 2))
    r["lat_comb"] = str(SUMA.latencia(N0, 1))
    r["lobulo_8"] = coma(lobulo_lateral(8), 1) + " dB"
    r["lobulo_inf"] = coma(20 * math.log10(abs(math.sin(1.5 * math.pi) / (1.5 * math.pi))), 1) + " dB"
    r["fcero_8"] = coma(1 / 8, 3)
    # ejercicios
    r["ej5_ff"] = coma(biestables(16, 32, 2))
    r["ej5_bits"] = coma(bits_sumador(16, 32, 2))
    r["ej6_lat1"] = str(SUMA.latencia(16, 1))
    r["ej6_lat2"] = str(SUMA.latencia(16, 2))
    r["ej6_ns1"] = coma(SUMA.latencia(16, 1) / 0.150, 1) + " ns"
    r["ej6_ns2"] = coma(SUMA.latencia(16, 2) / 0.250, 1) + " ns"
    r["ej7_cero1"] = coma(1e6 / 8 / 1e3, 0) + " kHz"
    r["ej7_100k"] = coma(20 * math.log10(respuesta(0.1, 8) / 8), 2) + " dB"
    r["ej7_lob"] = coma(lobulo_lateral(8), 1) + " dB"
    r["ej2_cad_16"] = str(bits_sumador(16, 16, 0))
    r["ej2_arb_16"] = str(bits_sumador(16, 16, 1))
    # banco: 07a
    ev = evidencia("07a-suma-ventana")["sintesis"]
    for fam, s in ev.items():
        if "recursos" in s:
            for rec, v in s["recursos"].items():
                r[f"{rec}_a_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        if s.get("fmax_mhz") and fam in ("ice40", "ecp5"):   # la de Gowin en nextpnr no es fiable
            r[f"fmax_a_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
    k = ev["kria"]
    r["objetivo_a_kria"] = coma(k["objetivo_mhz"]) + " MHz"
    r["wns_a_kria"] = coma(k["wns_ns"], 2) + " ns"
    r["fmax_a_kria"] = coma(k["fmax_mhz"], 0) + " MHz"
    r["lat_ns_kria"] = coma(SUMA.latencia(N0, 2) * 1000 / k["objetivo_mhz"], 1) + " ns"
    eb = evidencia("07b-bloqueante")["sintesis"]
    r["ff_b_ecp5"] = coma(eb["ecp5"]["recursos"]["ff"])
    # carrera
    c = traza("07b-carrera-retardo")
    r["carrera_1"] = coma(c["ciclos_retardo_1"])
    r["carrera_2"] = coma(c["ciclos_retardo_2"])
    r["carrera_total"] = coma(c["ciclos_retardo_1"] + c["ciclos_retardo_2"])
    # experimentos
    ex = evidencia("07b-experimentos")
    r["cerrojos_yosys_v"] = coma(ex["cerrojo_v.v"]["yosys"]["cerrojos"])
    r["cerrojos_vivado_sv"] = coma(ex["cerrojo_sv.sv"]["vivado"]["cerrojos"])
    r["ff_interfaz"] = coma(ex["interfaz.sv"]["yosys"]["biestables"])
    r["avisos_interfaz"] = coma(ex["interfaz.sv"]["yosys"]["avisos"])
    # barrido
    b = barrido()
    for clave0, v in b.items():
        clave = clave0.replace("-", "_")
        e = v.get("ecp5", {})
        if e.get("fmax_mhz"):
            r[f"fmax_{clave}"] = coma(e["fmax_mhz"], 0) + " MHz"
            r[f"lut_{clave}"] = coma(e["recursos"]["lut"])
            r[f"ff_{clave}"] = coma(e["recursos"]["ff"])
            r[f"acarreo_{clave}"] = coma(e["recursos"]["acarreo"])
        kk = v.get("kria", {})
        if kk.get("fmax_mhz"):
            r[f"kfmax_{clave}"] = coma(kk["fmax_mhz"], 0) + " MHz"
            r[f"klut_{clave}"] = coma(kk["recursos"]["lut"])
            r[f"kwns_{clave}"] = coma(kk["wns_ns"], 2) + " ns"
            r[f"kobj_{clave}"] = coma(kk["objetivo_mhz"]) + " MHz"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
