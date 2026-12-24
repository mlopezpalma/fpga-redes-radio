"""Cifras del capítulo 9 (Simulación y verificación): {=cap09.clave}.

Salen del modelo de hdl/09a-arbitro (y de una versión vectorizada con NumPy, comprobada contra él), de la
evidencia del banco (evidencia/09a-arbitro.json, evidencia/09a-cobertura.json) y de la verificación formal
(evidencia/09a-formal.json, que escribe hdl/09a-arbitro/formal/ejecuta.py).
Las funciones de este módulo las usan también figuras/09_graficas.py y figuras/09_figuras.py.

Uso: python calculos/cap09.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


ARB = _modelo("09a-arbitro")
N = 4
T_PRUEBA = 16
GAMMA = 0.5772156649015329


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def cientifico(v, dec=1):
    e = int(math.floor(math.log10(abs(v))))
    m = v / 10 ** e
    if round(m, dec) >= 10:
        m, e = m / 10, e + 1
    sup = str(e).translate(str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹"))
    return f"{coma(m, dec)}·10{sup}"


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- árbitro vectorizado
def paso_vec(estado, req, mutante=None):
    """Un flanco para B árbitros a la vez; estado = (ptr, gnt, racha), arrays de enteros."""
    ptr, gnt, racha = estado
    todas = req == (1 << N) - 1
    racha = np.where(todas, np.minimum(racha + 1, 7), 0)
    idx = np.zeros_like(ptr)
    hay = np.zeros(ptr.shape, bool)
    for k in range(N - 1, -1, -1):
        j = (ptr + k) % N
        b = ((req >> j) & 1).astype(bool)
        idx = np.where(b, j, idx)
        hay |= b
    if mutante == "m3":
        idx = np.where(todas & (ptr == N - 1), 0, idx)
    nuevo_gnt = np.where(hay, 1 << idx, gnt if mutante == "m2" else 0)
    if mutante == "m1":
        nuevo_ptr = np.where(hay, idx, ptr)
    elif mutante == "m4":
        nuevo_ptr = np.where(hay & ~(racha >= ARB.K4), (idx + 1) % N, ptr)
    else:
        nuevo_ptr = np.where(hay, (idx + 1) % N, ptr)
    return nuevo_ptr, nuevo_gnt, racha


def detecta(mutante, B, T=T_PRUEBA, semilla=9, carga=0.5):
    """Fracción de B pruebas aleatorias de T ciclos (tras un reset) en las que el mutante difiere del modelo."""
    rng = np.random.default_rng(semilla)
    cero = np.zeros(B, np.int64)
    bueno, malo = (cero, cero, cero), (cero, cero, cero)
    visto = np.zeros(B, bool)
    for _ in range(T):
        req = (rng.random((B, N)) < carga) @ (1 << np.arange(N))
        bueno = paso_vec(bueno, req)
        malo = paso_vec(malo, req, mutante)
        visto |= bueno[1] != malo[1]
    return visto


def comprueba_vectorizado(B=3000, T=40):
    """El modelo vectorizado da lo mismo que modelo.Arbitro, con y sin mutantes."""
    rng = np.random.default_rng(1)
    reqs = rng.integers(0, 1 << N, (T, B))
    reqs[5:12, :B // 3] = (1 << N) - 1               # rachas de todas las peticiones (dispara m4)
    for mut in (None, "m1", "m2", "m3", "m4"):
        cero = np.zeros(B, np.int64)
        e = (cero, cero, cero)
        refs = [ARB.Arbitro(N, mut) for _ in range(B)]
        for t in range(T):
            e = paso_vec(e, reqs[t], mut)
            esperado = [r.paso(int(x)) for r, x in zip(refs, reqs[t])]
            assert list(e[1]) == esperado, (mut, t)
    return True


@lru_cache(None)
def p_mutantes():
    """Probabilidad de detectar cada mutante en una prueba de T_PRUEBA ciclos (Monte Carlo del modelo)."""
    comprueba_vectorizado()
    B = {"m1": 200_000, "m2": 200_000, "m3": 200_000, "m4": 4_000_000}
    r = {}
    for m, b in B.items():
        tot = 0
        for s in range(b // 200_000):
            tot += int(detecta(m, 200_000, semilla=100 + s).sum())
        r[m] = (tot / b, b)
    return r


def rho_m4():
    """Secuencia que dispara m4: K4 flancos con todas las peticiones y uno que distingue el puntero."""
    return (1 / 16) ** ARB.K4 * (7 / 16)


def p_secuencia(rho, k, T=T_PRUEBA):
    return 1 - (1 - rho) ** (T - k + 1)


# ---------------------------------------------------------------- cobertura
def frecuencias_casillas(carga, ciclos=400_000, semilla=3):
    """Probabilidad por ciclo de cada casilla de cobertura (cruce y espera), del modelo en una corrida larga."""
    rng = np.random.default_rng(semilla)
    cob = {"cruce": {}, "espera": {}}
    arb = ARB.Arbitro(N)
    ultimo, esperando = 0, [0] * N
    reqs = (rng.random((ciclos, N)) < carga) @ (1 << np.arange(N))
    for req in reqs:
        req = int(req)
        g = arb.paso(req)
        cob["cruce"][(req, ultimo)] = cob["cruce"].get((req, ultimo), 0) + 1
        for i in range(N):
            if (g >> i) & 1:
                b = (i, min(esperando[i], N - 1))
                cob["espera"][b] = cob["espera"].get(b, 0) + 1
                esperando[i] = 0
            elif (req >> i) & 1:
                esperando[i] += 1
            else:
                esperando[i] = 0
        if g:
            ultimo = g.bit_length() - 1
    M = {"cruce": N << N, "espera": N * N}
    return {g: (np.array(list(d.values()) + [0] * (M[g] - len(d))) / ciclos) for g, d in cob.items()}


def cobertura_esperada(pi, n):
    """E[C(n)] = 1 − (1/M) Σ (1 − π_b)^n."""
    n = np.asarray(n, float)
    return 1 - np.mean([(1 - p) ** n for p in pi], axis=0)


def coleccionista(M):
    return M * sum(1 / k for k in range(1, M + 1))


def ciclos_completa(serie):
    return next((i + 1 for i, x in enumerate(serie) if x >= 1), None)


# ---------------------------------------------------------------- estados alcanzables
def alcanzables():
    """Estados (gnt, ptr) del árbitro que se alcanzan desde el reset, por búsqueda en anchura."""
    vistos, frontera = {(0, 0)}, [(0, 0)]
    while frontera:
        nueva = []
        for gnt, ptr in frontera:
            for req in range(1 << N):
                a = ARB.Arbitro(N)
                a.gnt, a.ptr = gnt, ptr
                a.paso(req)
                s = (a.gnt, a.ptr)
                if s not in vistos:
                    vistos.add(s)
                    nueva.append(s)
        frontera = nueva
    return vistos


def r_k_m4():
    return ARB.K4 + 1


def cifras_vel():
    """Velocidad del banco cocotb con Icarus (ciclos por segundo), medida en la caza de mutantes."""
    fo = evidencia("09a-formal")
    cazas = [c for m in fo["mutantes"].values() for c in m["caza"]]
    return sum(c["ciclos"] for c in cazas) / sum(c["segundos"] for c in cazas)


def cifras():
    r = {}
    ev = evidencia("09a-arbitro")
    fo = evidencia("09a-formal")
    cob = evidencia("09a-cobertura")
    # banco
    sim = ev["simulacion"]
    r["pruebas_icarus"] = str(sim["test_arbitro/icarus"]["pasan"])
    r["pruebas_ghdl"] = str(sim["test_arbitro/ghdl"]["pasan"])
    # probabilidad de detección
    pm = p_mutantes()
    for m, (p, b) in pm.items():
        r[f"p_{m}"] = coma(p, 4) if p > 1e-3 else cientifico(p, 2)
        r[f"inv_{m}"] = coma(int(round(1 / p)))
        r[f"n95_{m}"] = coma(int(math.ceil(math.log(0.05) / math.log(1 - p))))
        r[f"b_{m}"] = coma(b)
        caz = [c["pruebas"] for c in fo["mutantes"][m]["caza"]]
        r[f"caza_{m}"] = ", ".join(coma(int(x)) for x in caz)
        r[f"caza_media_{m}"] = coma(int(round(np.mean(caz))))
        r[f"bmc_paso_{m}"] = str(fo["mutantes"][m]["bmc"]["paso_fallo"])
        r[f"bmc_s_{m}"] = coma(fo["mutantes"][m]["bmc"]["segundos"], 1) + " s"
    r["rho_m4"] = cientifico(rho_m4(), 2)
    r["p_teo_m4"] = cientifico(p_secuencia(rho_m4(), ARB.K4 + 1), 2)
    r["k_m4"] = str(ARB.K4 + 1)
    r["posiciones_m4"] = str(T_PRUEBA - ARB.K4)
    r["t_prueba"] = str(T_PRUEBA)
    r["semillas"] = str(len(fo["mutantes"]["m1"]["caza"]))
    ciclos = sum(c["ciclos"] for m in fo["mutantes"].values() for c in m["caza"])
    seg = sum(c["segundos"] for m in fo["mutantes"].values() for c in m["caza"])
    vel = ciclos / seg
    r["vel_cocotb"] = coma(int(round(vel, -2))) + " ciclos/s"
    r["ciclos_m4"] = coma(int(np.mean([c["ciclos"] for c in fo["mutantes"]["m4"]["caza"]])))
    r["seg_m4"] = coma(np.mean([c["segundos"] for c in fo["mutantes"]["m4"]["caza"]]), 0) + " s"
    r["n95_tres"] = coma(-math.log(0.05), 2)
    # espacio de entradas
    I, d = N + 1, 20
    r["secuencias_20"] = f"2¹⁰⁰ ≈ {cientifico(2.0 ** (I * d), 1)}"
    r["anos_20"] = cientifico(2.0 ** (I * d) * d / vel / (365.25 * 86400), 0)
    r["bmc_s_original"] = coma(fo["original"]["bmc"]["segundos"], 1) + " s"
    r["prove_s"] = coma(fo["original"]["prove_k5"]["segundos"], 1) + " s"
    r["cover_pasos"] = ", ".join(str(x) for x in fo["original"]["cover"]["pasos_cubiertos"])
    est = alcanzables()
    r["alcanzables"] = str(len(est))
    r["codificables"] = str(1 << (N + 2))
    kmin = {}
    for clave, estado in fo["induccion"].items():
        n, k = map(int, clave.split(","))
        if estado == "PASS":
            kmin[n] = min(kmin.get(n, 99), k)
    r["kmin"] = ", ".join(f"{kmin[n]}" for n in sorted(kmin))
    r["kmin_ok"] = "sí" if all(kmin[n] == n + 1 for n in kmin) else "no"
    # cobertura medida
    for est_, nom in (("uniforme", "u"), ("carga_alta", "a")):
        for g in ("cruce", "espera"):
            serie = cob[est_][g]
            c = ciclos_completa(serie)
            r[f"cob_{g}_{nom}"] = coma(int(c)) if c else "nunca"
            r[f"cobfin_{g}_{nom}"] = coma(100 * serie[-1], 1) + " %"
    r["coleccionista_64"] = coma(coleccionista(64), 0)
    r["coleccionista_16"] = coma(coleccionista(16), 0)
    r["casillas_cruce"] = str(N << N)
    r["casillas_espera"] = str(N * N)
    pi = frecuencias_casillas(0.5)
    r["pi_min_espera_u"] = cientifico(min(pi["espera"]), 1)
    r["pi_min_cruce_a"] = cientifico(min(x for x in frecuencias_casillas(0.9)["cruce"] if x > 0), 1)
    r["pi_cero_a"] = cientifico(0.1 ** 4, 0)
    h = cob["carga_alta"]["histograma_espera"]
    r["hist_espera"] = ", ".join(coma(int(x)) for x in h[:N])
    r["hist_mas"] = str(h[N])
    r["servicios_a"] = coma(int(sum(h)))
    # síntesis
    s = ev.get("sintesis", {})
    for fam, d_ in s.items():
        if "recursos" in d_:
            for rec, v in d_["recursos"].items():
                r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        if d_.get("fmax_mhz") and fam in ("ice40", "ecp5"):
            r[f"fmax_{fam}"] = coma(d_["fmax_mhz"], 0) + " MHz"
    if "kria" in s:
        r["objetivo_kria"] = coma(s["kria"]["objetivo_mhz"]) + " MHz"
        r["wns_kria"] = coma(s["kria"]["wns_ns"], 3) + " ns"
    # ejercicios
    r["ej5_n"] = coma(int(math.ceil(math.log(0.01) / math.log(1 - pm["m4"][0]))))
    r["ej5_ciclos"] = coma(int(math.ceil(math.log(0.01) / math.log(1 - pm["m4"][0]))) * (T_PRUEBA + 1))
    r["ej6_c"] = coma(100 * (1 - (1 - 1 / 64) ** 200), 1) + " %"
    r["ej6_n"] = coma(coleccionista(64), 1)
    r["ej7_seq"] = cientifico(2.0 ** (5 * 8), 2)
    r["ej7_s"] = cientifico(2.0 ** (5 * 8) * 8 / vel, 2)
    r["ej7_anos"] = cientifico(2.0 ** (5 * 8) * 8 / vel / (365.25 * 86400), 2)
    r["ej5_seg"] = coma(int(math.ceil(math.log(0.01) / math.log(1 - pm["m4"][0]))) * (T_PRUEBA + 1) / vel / 60,
                        0) + " min"
    rho8 = (1 / 16) ** 8 * (7 / 16)
    r["ej8_rho"] = cientifico(rho8, 2)
    r["ej8_p"] = cientifico(p_secuencia(rho8, 9), 2)
    for d_, suf in (("09-e10-arbitro-n5", "n5"), ("09-e9-prioridad-fija", "fija")):
        f = REPO / "evidencia" / f"{d_}.json"
        if f.exists():
            for fam, x in json.loads(f.read_text(encoding="utf-8")).get("sintesis", {}).items():
                if "recursos" in x:
                    r[f"lut_{fam}_{suf}"] = coma(x["recursos"]["lut"])
                    r[f"ff_{fam}_{suf}"] = coma(x["recursos"]["ff"])
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
