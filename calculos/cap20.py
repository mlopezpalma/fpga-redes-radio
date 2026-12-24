"""Cifras del capítulo 20 (Buses en chip: AXI, Wishbone, Avalon y APB): {=cap20.clave}.

Salen de la evidencia del banco: evidencia/trazas/20a-caudal.json (ciclos por ráfaga del esclavo
20a), evidencia/trazas/20b-medidas.json (caudal y esperas medidos en el conmutador 20b) y, para los
recursos, evidencia/20a-esclavo-axi.json y 20b-conmutador-axis.json; mientras no estén
sintetizados, esas claves dicen «a sintetizar». Lo demás, de NumPy y de los modelos de Python
(hdl/20a-esclavo-axi/modelo.py y hdl/20b-conmutador-axis/modelo.py). Las funciones las usan
también figuras/20_graficas.py y figuras/20_figuras.py.

Uso: python calculos/cap20.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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
EVID = REPO / "evidencia"
NO_SINT = "a sintetizar"


def _modulo(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


AXI = _modulo("modelo20a", "hdl/20a-esclavo-axi/modelo.py")
SW = _modulo("modelo20b", "hdl/20b-conmutador-axis/modelo.py")


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        v = int(v)
        s = f"{abs(v):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(v))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def pct(v, dec=1):
    return coma(100 * v, dec) + " %"


def _json(ruta):
    return json.loads((EVID / ruta).read_text(encoding="utf-8"))


# ---------------------------------------------------------------- ráfagas (eq:direccion, eq:4k)
def frontera_wrap(a0, n, s):
    """Wrap_Boundary de la norma: INT(A0 / (n·2^s)) · n·2^s."""
    t = n << s
    return (a0 // t) * t


def p_cruce(n, s, frontera=4096):
    """Probabilidad de que una ráfaga INCR de n datos de 2^s bytes, con inicio alineado al azar,
    cruce un límite de `frontera` bytes (eq:4k): (n − 1)·2^s / frontera."""
    return min(1.0, (n - 1) * (1 << s) / frontera)


def p_cruce_mc(n, s, ensayos=20000, semilla=20):
    rng = random.Random(semilla)
    cruza = 0
    for _ in range(ensayos):
        a = rng.randrange(0, 1 << 16) & ~((1 << s) - 1)
        cruza += bool(AXI.ilegal(a, n - 1, s, AXI.INCR, nb_bus=max(4, 1 << s)))
    return cruza / ensayos


def trozos_4k(a0, nbytes, s, nmax=256):
    """Ráfagas INCR en que se parte una transferencia de nbytes desde a0 (sin cruzar 4 KB)."""
    r, a = [], a0
    fin = a0 + nbytes
    while a < fin:
        limite = min(fin, (a // 4096 + 1) * 4096, a + (nmax << s))
        r.append((a, (limite - a) >> s))
        a = limite
    return r


# ---------------------------------------------------------------- caudal (eq:una, eq:pendientes)
def medidas_20a():
    return _json("trazas/20a-caudal.json")["medidas"]


def c_medido():
    """Ciclos de cabecera de una ráfaga en 20a: ciclos medidos − n (lectura y escritura)."""
    m = medidas_20a()
    cl = {round(x["ciclos_lectura"] - x["n"], 3) for x in m}
    ce = {round(x["ciclos_escritura"] - x["n"], 3) for x in m}
    assert len(cl) == 1 and len(ce) == 1, (cl, ce)
    return int(cl.pop()), int(ce.pop())


def eta(n, c, L, N=1):
    """Fracción de ciclos con dato en el canal R: min(1, N·n / (n + c + L))."""
    return np.minimum(1.0, N * np.asarray(n, float) / (np.asarray(n, float) + c + L))


def n_pendientes(n, c, L):
    """Ráfagas pendientes que tapan la latencia (ley de Little): ⌈(n + c + L) / n⌉."""
    return math.ceil((n + c + L) / n)


# ---------------------------------------------------------------- orden por ID (eq:orden)
def armonico(k):
    return sum(1 / j for j in range(1, k + 1))


def orden_mc(k, ensayos=20000, semilla=20):
    """Media de la finalización del k-ésimo con el mismo ID: max de k exponenciales de media 1."""
    rng = np.random.default_rng(semilla)
    lat = rng.exponential(1.0, size=(ensayos, k))
    return float(np.maximum.accumulate(lat, axis=1)[:, -1].mean())


# ---------------------------------------------------------------- comparación de buses (eq:buses)
def ciclos_bus(bus, n, w=0, L=1, c=2):
    """Ciclos para n palabras con w esperas por transferencia y latencia L (eq:buses)."""
    n = np.asarray(n, float)
    return {"apb": n * (2 + w), "wb_clasico": n * (1 + w), "wb_segmentado": L + n,
            "avalon": L + n, "axi_lite": n * 3.0, "axi4": c + n}[bus]


# ---------------------------------------------------------------- arbitraje (eq:peor-caso, eq:jain)
def peor_rotatorio(M, B):
    """Espera máxima con turno rotatorio, en ciclos desde que sube TVALID hasta el primer dato."""
    return (M - 1) * (B + 1) + 1


def jain(x):
    x = np.asarray(x, float)
    return float(x.sum() ** 2 / (len(x) * (x ** 2).sum())) if x.sum() > 0 else float("nan")


def medidas_20b():
    return _json("trazas/20b-medidas.json")


def reparto_fijo(lam, capacidad):
    """Prioridad fija: cada maestro se lleva lo que pide o lo que dejan los de delante."""
    x, resto = [], capacidad
    for la in lam:
        x.append(min(la, resto))
        resto -= x[-1]
    return x


def carga_sola(p, B, ciclos=40000):
    """Datos por ciclo que pide un maestro solo, con probabilidad p de empezar paquete si está libre."""
    r = SW.simula(m=1, s=1, ciclos=ciclos, largo=B, carga=[p], destinos=[[0]])
    return r["servidos"][0] / ciclos


def arbitraje_modelo(p, B=4, M=4, fija=False, ciclos=40000, semilla=20):
    r = SW.simula(m=M, s=1, ciclos=ciclos, largo=B, carga=[p] * M, destinos=[[0]] * M,
                  fija=fija, semilla=semilla)
    x = [v / ciclos for v in r["servidos"]]
    w = [float(np.mean(e)) if e else float("nan") for e in r["esperas"]]
    return x, w, [max(e) if e else 0 for e in r["esperas"]]


# ---------------------------------------------------------------- crossbar (eq:crossbar)
def servidas_frescas(M, S):
    """Salidas ocupadas por ranura con destinos nuevos e independientes: S·(1 − (1 − 1/S)^M)."""
    return S * (1 - (1 - 1 / S) ** M)


def crossbar_modelo(N, B=1, ciclos=30000, semilla=20):
    """Caudal por salida de un crossbar N×N saturado con bloqueo de cabeza de cola (modelo 20b)."""
    r = SW.simula(m=N, s=N, ciclos=ciclos, largo=B, semilla=semilla)
    return sum(r["servidos"]) / ciclos / N * (B + 1) / B


# ---------------------------------------------------------------- multiplexores (eq:lut-mux)
def mux_por_lut(k):
    """Mayor m tal que un multiplexor m:1 (m datos + log2 m selecciones) cabe en una LUT de k."""
    m = 1
    while 2 * m + int(math.log2(2 * m)) <= k:
        m *= 2
    return m


def luts_mux(N, k):
    """LUT por bit de un multiplexor N:1 en árbol de multiplexores m:1."""
    m = mux_por_lut(k)
    return math.ceil((N - 1) / (m - 1)) if N > 1 else 0


def luts_interconexion(M, S, wf, wb, k, crossbar=True):
    """Multiplexores de ida (wf bits por maestro) y de vuelta (wb bits por esclavo)."""
    if crossbar:
        return S * wf * luts_mux(M, k) + M * wb * luts_mux(S, k)
    return wf * luts_mux(M, k) + wb * luts_mux(S, k)


# ---------------------------------------------------------------- FIFO asíncrona (eq:cdc)
def fifo_asincrona(D, fe, fl, s=2, T=3000.0, fase=0.37):
    """Caudal (datos por unidad de tiempo) de una FIFO asíncrona de D plazas con sincronizadores de
    s biestables, escritor y lector siempre dispuestos. Modelo flanco a flanco de los punteros."""
    tw, tr = 1 / fe, 1 / fl
    nw = nr = wptr = rptr = lecturas = 0
    cw, cr = [0] * s, [0] * s
    t0 = 0.2 * T
    while True:
        te, tl = nw * tw, (nr + fase) * tr
        if min(te, tl) > T:
            break
        if te <= tl:
            lleno = wptr - cw[-1] >= D
            cw = [rptr] + cw[:-1]
            wptr += 0 if lleno else 1
            nw += 1
        else:
            vacio = cr[-1] == rptr
            cr = [wptr] + cr[:-1]
            if not vacio:
                rptr += 1
                lecturas += tl > t0
            nr += 1
    return lecturas / (T - t0)


def cota_cdc(D, fe, fl, s=2):
    """Caudal garantizado: min(fe, fl, D / Trt) con Trt = (s + 1)(1/fe + 1/fl)."""
    return min(fe, fl, D / ((s + 1) * (1 / fe + 1 / fl)))


def d_min_cdc(fe, fl, s=2):
    return math.ceil((s + 1) * min(fe, fl) * (1 / fe + 1 / fl))


# ---------------------------------------------------------------- síntesis
def sintesis(diseno, familia, recurso):
    try:
        s = _json(f"{diseno}.json").get("sintesis", {}).get(familia)
    except FileNotFoundError:
        return NO_SINT
    if not s or "error" in s:
        return NO_SINT
    if recurso == "fmax":
        return f"{coma(s['fmax_mhz'], 0)} MHz" if s.get("fmax_mhz") else NO_SINT
    return coma(int(s["recursos"][recurso]))


def claves():
    k = {}
    # direcciones de ejemplo (eq:direccion)
    a0 = 0x48
    k["ej_wrap"] = ", ".join(f"0x{d:02X}" for d in AXI.direcciones(a0, 3, 2, AXI.WRAP))
    k["ej_incr"] = ", ".join(f"0x{d:02X}" for d in AXI.direcciones(a0, 3, 2, AXI.INCR))
    k["ej_frontera"] = f"0x{frontera_wrap(a0, 4, 2):02X}"
    k["fronteras_48"] = ", ".join(f"0x{frontera_wrap(0x48, n, 2):02X}" for n in (4, 8, 16))
    k["fin_wrap16_48"] = f"0x{max(AXI.direcciones(0x48, 15, 2, AXI.WRAP)):02X}"
    k["ej_wrap8"] = ", ".join(f"0x{d:03X}" for d in AXI.direcciones(0x0F4, 7, 2, AXI.WRAP))
    k["ej_wrap8_frontera"] = f"0x{frontera_wrap(0x0F4, 8, 2):03X}"
    # carriles (eq:carril)
    k["ej_carril_byte"] = ", ".join(str(AXI.carriles(0x201 + j, 0, 4)[0]) for j in range(5))
    k["ej_carril_media"] = "; ".join("{}–{}".format(*AXI.carriles(a, 1, 4))
                                     for a in AXI.direcciones(0x302, 3, 1, AXI.INCR))
    k["ej_carril_desal"] = "{}–{}".format(*AXI.carriles(0x1003, 2, 8))
    # 4 KB (eq:4k)
    k["p4k_16_32"] = pct(p_cruce(16, 2))
    k["p4k_256_32"] = pct(p_cruce(256, 2))
    k["p4k_256_128"] = pct(p_cruce(256, 4))
    k["p4k_mc_256_32"] = pct(p_cruce_mc(256, 2))
    k["n_max_4k_128"] = str(4096 // 16)
    tr = trozos_4k(0x0F00, 8192, 3)
    k["trozos_ej"] = str(len(tr))
    k["trozos_ej_lista"] = "; ".join(f"0x{a:04X} × {n}" for a, n in tr)
    # caudal medido en 20a
    cl, ce = c_medido()
    k["c_l"], k["c_e"] = str(cl), str(ce)
    m = {x["n"]: x for x in medidas_20a()}
    k["ciclos_256"] = coma(int(m[256]["ciclos_lectura"]))
    k["ciclos_1"] = coma(int(m[1]["ciclos_lectura"]))
    k["eta_1"], k["eta_16"], k["eta_256"] = (pct(float(eta(n, cl, 0))) for n in (1, 16, 256))
    k["eta_16_L30"] = pct(float(eta(16, cl, 30)))
    k["eta_256_L30"] = pct(float(eta(256, cl, 30)))
    k["mbs_16_L30"] = coma(float(eta(16, cl, 30)) * 4 * 100, 0) + " MB/s"
    k["npend_16_L30"] = str(n_pendientes(16, cl, 30))
    k["npend_1_L30"] = str(n_pendientes(1, cl, 30))
    k["npend_4_L100"] = str(n_pendientes(4, cl, 100))
    k["npend_64_L100"] = str(n_pendientes(64, cl, 100))
    # orden (eq:orden)
    k["h8"] = coma(armonico(8))
    k["h8_mc"] = coma(orden_mc(8))
    k["orden_media8"] = coma(np.mean([armonico(j) for j in range(1, 9)]))
    # buses (eq:buses), 32 bits a 100 MHz, n = 16
    for bus in ("apb", "wb_clasico", "wb_segmentado", "avalon", "axi_lite", "axi4"):
        w = 1 if bus == "wb_clasico" else 0
        k[f"bpc_{bus}"] = coma(4 * 16 / float(ciclos_bus(bus, 16, w=w, c=cl)))
        k[f"mbs_{bus}"] = coma(400 * 16 / float(ciclos_bus(bus, 16, w=w, c=cl)), 0) + " MB/s"
    # arbitraje (20b)
    d = medidas_20b()
    a = d["arbitraje"]
    B = a["largo"]
    k["B_arb"] = str(B)
    k["peor_rr"] = str(peor_rotatorio(4, B))
    k["peor_rr_8_16"] = str(peor_rotatorio(8, 16))
    mm = a["medidas"]
    k["rr_max_med"] = str(max(max(v for v in x["espera_max"] if v is not None)
                              for kk, x in mm.items() if kk.startswith("rot")))
    k["rr_sat_x"] = coma(mm["rotatorio_p1.0"]["servidos"][0], 3)
    k["fija_sat_x0"] = coma(mm["fija_p1.0"]["servidos"][0], 3)
    k["cap_bus"] = coma(B / (B + 1), 3)
    x01 = mm["fija_p0.1"]
    k["fija01_x"] = "; ".join(coma(v, 3) for v in x01["servidos"])
    k["fija01_w"] = "; ".join(coma(v, 1) for v in x01["espera_media"])
    k["fija01_wmax3"] = str(x01["espera_max"][3])
    r01 = mm["rotatorio_p0.1"]
    k["rr01_x"] = "; ".join(coma(v, 3) for v in r01["servidos"])
    k["rr01_w"] = "; ".join(coma(v, 1) for v in r01["espera_media"])
    def wmed(x):
        return sum(a * b for a, b in zip(x["servidos"], x["espera_media"])) / sum(x["servidos"])
    k["wmed_fija01"], k["wmed_rr01"] = coma(wmed(x01), 1), coma(wmed(r01), 1)
    k["jain_rr01"] = coma(jain(r01["servidos"]), 3)
    k["jain_fija01"] = coma(jain(x01["servidos"]), 3)
    k["jain_fija_sat"] = coma(jain(mm["fija_p1.0"]["servidos"]), 3)
    lam01 = carga_sola(0.1, B)
    k["lam01"] = coma(lam01, 3)
    k["fija01_teo"] = "; ".join(coma(v, 3) for v in reparto_fijo([lam01] * 4, B / (B + 1)))
    # crossbar (eq:crossbar)
    c = d["caudal"]
    for kk, v in c.items():
        k[f"med_{kk}"] = coma(v, 3)
    for Bq in (1, 4, 16):
        k[f"teo_bus_B{Bq}"] = coma(Bq / (Bq + 1), 3)
        k[f"teo_xbar_B{Bq}"] = coma(servidas_frescas(2, 2) * Bq / (Bq + 1), 3)
    k["frescas_22"] = coma(servidas_frescas(2, 2), 2)
    k["frescas_inf"] = coma(1 - 1 / math.e, 3)
    k["hol_inf"] = coma(2 - math.sqrt(2), 3)
    k["hol_8"] = coma(crossbar_modelo(8), 3)
    k["frescas_8"] = coma(servidas_frescas(8, 8) / 8, 3)
    # multiplexores (eq:lut-mux): 20b con DW = 16
    wf, wb = 16 + 1 + 1, 1        # ida: TDATA, TLAST, TVALID; vuelta: TREADY
    for kk, (M, S) in {"4x2": (4, 2), "8x8": (8, 8)}.items():
        for lut in (4, 6):
            k[f"lut{lut}_xbar_{kk}"] = coma(luts_interconexion(M, S, wf, wb, lut))
            k[f"lut{lut}_bus_{kk}"] = coma(luts_interconexion(M, S, wf, wb, lut, False))
    k["m_lut4"], k["m_lut6"] = str(mux_por_lut(4)), str(mux_por_lut(6))
    k["mux16_lut4"], k["mux16_lut6"] = str(luts_mux(16, 4)), str(luts_mux(16, 6))
    # FIFO asíncrona (eq:cdc)
    k["dmin_igual"] = str(d_min_cdc(1, 1))
    k["dmin_100_50"] = str(d_min_cdc(1, 0.5))
    k["cdc_d2"] = coma(fifo_asincrona(2, 1, 1), 2)
    k["cdc_d4"] = coma(fifo_asincrona(4, 1, 1), 2)
    k["cdc_d6"] = coma(fifo_asincrona(6, 1, 1), 2)
    k["cdc_cota_d4"] = coma(cota_cdc(4, 1, 1), 2)
    # memoria de 20a y bloques (EBR de 18 kbit en ECP5, 4 kbit en iCE40, BSRAM de 18 kbit en Gowin)
    kbit = 256 * 32 / 1024
    k["mem_kbit"] = coma(int(kbit)) + " kbit"
    k["mem_ebr_ice40"] = str(math.ceil(kbit / 4))
    # ejercicios
    k["ej6_carriles"] = "; ".join("0x{:03X}: {}–{}".format(a, *AXI.carriles(a, 1, 4))
                                  for a in AXI.direcciones(0x103, 3, 1, AXI.INCR))
    e7 = float(eta(8, 2, 40))
    k["ej7_eta1"] = pct(e7)
    k["ej7_n"] = str(n_pendientes(8, 2, 40))
    k["ej7_mbs1"] = coma(e7 * 8 * 100, 0) + " MB/s"
    k["ej7_mbs_n"] = coma(8 * 100, 0) + " MB/s"
    k["ej7_eta_n4"] = pct(float(eta(8, 2, 40, 4)))
    for lut in (4, 6):
        k[f"ej8_xbar_lut{lut}"] = coma(luts_interconexion(4, 4, 34, 1, lut))
        k[f"ej8_bus_lut{lut}"] = coma(luts_interconexion(4, 4, 34, 1, lut, False))
        k[f"ej8_l4_lut{lut}"] = str(luts_mux(4, lut))
    k["ej9_dmin"] = str(d_min_cdc(200, 50))
    k["ej9_trt_ns"] = coma(3 * (1 / 200 + 1 / 50) * 1000, 0) + " ns"
    nraf = 64 * (1 - 50 / 200) + 3
    k["ej9_nmax"] = coma(nraf, 0)
    k["ej9_prof"] = str(2 ** math.ceil(math.log2(nraf)))
    k["ej2_trozos"] = str(len(trozos_4k(0x0F80, 4096, 2)))
    k["ej2_lista"] = "; ".join(f"0x{a:04X} × {n}" for a, n in trozos_4k(0x0F80, 4096, 2))
    k["ej2_p"] = pct(p_cruce(64, 3))
    k["peor_sb"] = str((4 - 1) * 4 + 1)
    k["h4"] = coma(armonico(4))
    k["h16"] = coma(armonico(16))
    # síntesis (la rellena el Orquestador al sintetizar)
    for dis, cl_ in (("20a-esclavo-axi", "a"), ("20b-conmutador-axis", "b")):
        for fam in ("ecp5", "ice40", "gowin", "xilinx"):
            for rec in ("lut", "ff", "bram"):
                k[f"{cl_}_{rec}_{fam}"] = sintesis(dis, fam, rec)
            k[f"{cl_}_fmax_{fam}"] = sintesis(dis, fam, "fmax")
    return k


if __name__ == "__main__":
    print(json.dumps(claves(), ensure_ascii=False, indent=1))
