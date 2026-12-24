"""Cifras del capítulo 28 (La FFT en hardware): {=cap28.clave}.

Todo sale de aquí: del modelo bit a bit de hdl/28a-fft (modelo.py), de la evidencia del banco
(evidencia/28a-fft.json y las de las soluciones) o de NumPy. Las funciones las usan también
figuras/28_graficas.py y figuras/28_figuras.py.

Uso: python calculos/cap28.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import re
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True   # importar el modelo no debe dejar __pycache__ en hdl/

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))


def _modelo(diseno):
    spec = importlib.util.spec_from_file_location(f"modelo_{diseno.replace('-', '_')}",
                                                  REPO / "hdl" / diseno / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


FFT = _modelo("28a-fft")
A16 = 32767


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


# ---------------------------------------------------------------- señales de prueba
def trama_circulo(N, rng, A=A16):
    """N muestras complejas uniformes en el círculo |x| ≤ A (enteras, por suelo)."""
    r = A * np.sqrt(rng.random(N))
    a = 2 * np.pi * rng.random(N)
    return np.floor(r * np.cos(a)).astype(np.int64), np.floor(r * np.sin(a)).astype(np.int64)


def fft_c(x, **kw):
    """Modelo de 28a sobre un vector complejo de enteros; devuelve complejo."""
    r, i = FFT.fft(np.real(x).astype(np.int64), np.imag(x).astype(np.int64), **kw)
    return r + 1j * i


# ---------------------------------------------------------------- ruido de la FFT en coma fija
@lru_cache(maxsize=None)
def ruido(N, W=16, escala=-1, previa=False, T=18, tramas=None, semilla=23):
    """(potencia de señal por bin, potencia de error por bin) en LSB², midiendo el modelo bit a bit
    frente a la DFT exacta de la entrada x/N. La entrada usa todo el círculo de W bits.
    previa: la entrada se divide entre N antes (redondeada) y no se escala ninguna etapa."""
    rng = np.random.default_rng(semilla + N + W)
    A = (1 << (W - 1)) - 1
    F = tramas or max(4, 8192 // N)
    ps = pe = 0.0
    for _ in range(F):
        xr, xi = trama_circulo(N, rng, A)
        ref = np.fft.fft(xr + 1j * xi) / N
        if previa:
            zr = np.round(xr / N).astype(np.int64)
            zi = np.round(xi / N).astype(np.int64)
            y = fft_c(zr + 1j * zi, N=N, W=W, escala=0, T=T)
        else:
            y = fft_c(xr + 1j * xi, N=N, W=W, escala=escala, T=T)
        ps += np.mean(np.abs(ref) ** 2) / F
        pe += np.mean(np.abs(y - ref) ** 2) / F
    return ps, pe


def snr(N, **kw):
    ps, pe = ruido(N, **kw)
    return 10 * math.log10(ps / pe)


@lru_cache(maxsize=None)
def inyectado(N, tramas=32, semilla=5):
    """Ruido complejo que añade cada etapa (LSB²), medido frente a la etapa exacta con la misma entrada."""
    rng = np.random.default_rng(semilla)
    S = N.bit_length() - 1
    inj = np.zeros(S)
    for _ in range(tramas):
        xr, xi = trama_circulo(N, rng)
        et = []
        FFT.fft(xr, xi, N=N, etapas=et)
        prev = (xr + 1j * xi).astype(complex)
        for s in range(S):
            D = N >> (s + 1)
            v = prev.reshape(-1, 2, D)
            w = np.exp(-2j * np.pi * np.arange(D) / (2 * D))
            ex = np.stack([(v[:, 0] + v[:, 1]) / 2, (v[:, 0] - v[:, 1]) / 2 * w], axis=1).reshape(N)
            got = et[s][0] + 1j * et[s][1]
            inj[s] += np.mean(np.abs(got - ex) ** 2) / tramas
            prev = got.astype(complex)
    return inj


def sigma_etapa(N, s):
    """Cota del ruido complejo que añade la etapa s: 1/4 de dividir entre 2 y 1/6 del producto en las
    diferencias con giro no trivial (k ≠ 0 y k ≠ D/2)."""
    D = N >> (s + 1)
    frac = (D - 2) / (2 * D) if D >= 2 else 0.0
    return 0.25 + frac / 6


def ruido_teorico(N, escala=True):
    S = N.bit_length() - 1
    if escala:
        return sum(2.0 ** -(S - 1 - s) * sigma_etapa(N, s) for s in range(S))
    return N / 6 + sum(2.0 ** (S - 1 - s) * (sigma_etapa(N, s) - 0.25) for s in range(S))


def crecimiento(N, tipo, semilla=7):
    """Máxima componente (en unidades de la entrada) tras cada etapa, sin escalar y sin saturar."""
    rng = np.random.default_rng(semilla)
    A = 1000
    if tipo == "continua":
        xr, xi = np.full(N, A, dtype=np.int64), np.zeros(N, dtype=np.int64)
    elif tipo == "tono":
        n = np.arange(N)
        xr = np.round(A * np.cos(2 * np.pi * 5 * n / N)).astype(np.int64)
        xi = np.round(A * np.sin(2 * np.pi * 5 * n / N)).astype(np.int64)
    else:
        xr, xi = trama_circulo(N, rng, A)
    et = []
    FFT.fft(xr, xi, N=N, W=48, escala=0, etapas=et)
    return [1.0] + [max(np.abs(r).max(), np.abs(i).max()) / A for r, i in et]


def sin_saturacion(N, tramas=40, semilla=11):
    """¿Da lo mismo el modelo con W = 16 que con W = 24 (sin límite) para entradas en el círculo?"""
    rng = np.random.default_rng(semilla)
    for _ in range(tramas):
        xr, xi = trama_circulo(N, rng)
        a = FFT.fft(xr, xi, N=N)
        b = FFT.fft(xr, xi, N=N, W=24)
        if not (np.array_equal(a[0], b[0]) and np.array_equal(a[1], b[1])):
            return False
    return True


def saturaciones(N, tramas=40, semilla=12):
    """Bins distintos de los del modelo sin límite, con componentes en todo el rango de 16 bits."""
    rng = np.random.default_rng(semilla)
    dist = 0
    for _ in range(tramas):
        xr = rng.integers(-32768, 32768, N)
        xi = rng.integers(-32768, 32768, N)
        a = FFT.fft(xr, xi, N=N)
        b = FFT.fft(xr, xi, N=N, W=24)
        dist += int(np.sum((a[0] != b[0]) | (a[1] != b[1])))
    return dist, tramas * N


def sesgo_redondeo(N=256, tramas=64, semilla=3):
    """Media del error en el bin 0 con redondeo al par (el del diseño) y con «suma ½ y trunca»."""
    rng = np.random.default_rng(semilla)
    medias = {}
    for nombre, mitad in (("par", FFT.mitad), ("arriba", lambda v: (v + 1) >> 1)):
        orig = FFT.mitad
        FFT.mitad = mitad
        e = []
        for _ in range(tramas):
            xr, xi = trama_circulo(N, rng)
            y = fft_c(xr + 1j * xi, N=N)
            e.append((y[0] - np.sum(xr + 1j * xi) / N).real)
        FFT.mitad = orig
        medias[nombre] = float(np.mean(e))
    return medias


def espectro_tono(N=256, k0=20.3, A=30000, ventana=False, W=16):
    """Espectro en dB respecto de la plena escala (amplitud 2^(W-1)) de un tono complejo en k0, por el modelo."""
    n = np.arange(N)
    w = 0.5 - 0.5 * np.cos(2 * np.pi * n / N) if ventana else np.ones(N)
    x = A * w * np.exp(2j * np.pi * k0 * n / N)
    xq = np.round(x.real) + 1j * np.round(x.imag)
    y = fft_c(xq, N=N, W=W)
    return 20 * np.log10(np.maximum(np.abs(y), 1e-3) / (1 << (W - 1)))


def rango_tono(N, semilla=9, W=16):
    """Tono complejo de amplitud 2^(W-1)-1 centrado en un bin: potencia del bin frente al peor bin de
    error de los demás (dB): el SFDR que deja la aritmética de la FFT."""
    rng = np.random.default_rng(semilla)
    A = (1 << (W - 1)) - 1
    res = []
    for _ in range(4):
        k0 = int(rng.integers(1, N // 2))
        fase = 2 * np.pi * rng.random()
        n = np.arange(N)
        x = A * np.exp(1j * (2 * np.pi * k0 * n / N + fase))
        xq = np.floor(x.real) + 1j * np.floor(x.imag)
        y = fft_c(xq, N=N, W=W)
        ref = np.fft.fft(xq) / N
        err = np.abs(y - ref) ** 2
        res.append(10 * np.log10(np.abs(ref[k0]) ** 2 / np.max(np.delete(err, k0))))
    return float(np.mean(res))


def dirichlet(theta, N):
    return np.abs(np.sin(N * theta / 2) / (N * np.sin(theta / 2)))


def perdida_festoneo(ventana=False, N=256):
    """Pérdida (dB) de un tono a medio bin frente a uno centrado."""
    n = np.arange(N)
    w = 0.5 - 0.5 * np.cos(2 * np.pi * n / N) if ventana else np.ones(N)
    centro = abs(np.sum(w))
    medio = abs(np.sum(w * np.exp(2j * np.pi * 0.5 * n / N)))
    return 20 * math.log10(medio / centro)


def perdida(delta, ventana=False, N=256):
    n = np.arange(N)
    w = 0.5 - 0.5 * np.cos(2 * np.pi * n / N) if ventana else np.ones(N)
    return 20 * math.log10(abs(np.sum(w * np.exp(2j * np.pi * delta * n / N))) / abs(np.sum(w)))


def lobulo_lateral(ventana=False, N=256):
    n = np.arange(N)
    w = 0.5 - 0.5 * np.cos(2 * np.pi * n / N) if ventana else np.ones(N)
    f = np.abs(np.fft.fft(w, 64 * N))
    f /= f[0]
    k = 64 * (2 if ventana else 1)        # primer cero
    return 20 * math.log10(f[k:32 * N].max())


# ---------------------------------------------------------------- evidencia del banco
def evidencia(nombre):
    p = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def camino(nombre):
    """Reloj a salida, lógica, rutado y Fmax de un informe de camino crítico de nextpnr guardado."""
    p = REPO / "evidencia" / "caminos" / f"{nombre}.txt"
    if not p.exists():
        return None
    t = p.read_text(encoding="utf-8")
    pasos = re.findall(r"Info:\s+(clk-to-q|logic|routing|setup)\s+([\d.]+)", t)
    fmax = re.search(r"Max frequency for clock[^:]*:\s+([\d.]+) MHz", t)
    return {"cq": sum(float(v) for k, v in pasos if k == "clk-to-q"),
            "logica": sum(float(v) for k, v in pasos if k in ("clk-to-q", "logic", "setup")),
            "rutado": sum(float(v) for k, v in pasos if k == "routing"),
            "fmax": float(fmax.group(1)) if fmax else None}


def multiplicadores(N):
    """Multiplicadores reales del 28a (4 por etapa con giros no triviales) y del radix-2² SDF."""
    S = N.bit_length() - 1
    return 4 * max(S - 2, 0), 4 * max(S // 2 - 1, 0)


def cifras():
    r = {}
    # coste de la DFT frente a la FFT
    for N in (64, 256, 1024):
        S = N.bit_length() - 1
        r[f"dft_{N}"] = coma(N * N)
        r[f"fft_{N}"] = coma(N // 2 * S)
        r[f"ahorro_{N}"] = coma(N * N / (N // 2 * S), 0)
    # arquitectura
    for N in (64, 256):
        S = N.bit_length() - 1
        r[f"lat_{N}"] = coma(FFT.latencia(N))
        r[f"mem_sdf_{N}"] = coma(N - 1)
        r[f"bits_mem_{N}"] = coma((2 * N - 1) * 32)
        r[f"mult_{N}"] = coma(multiplicadores(N)[0])
        r[f"mult_r22_{N}"] = coma(multiplicadores(N)[1])
        r[f"rom_{N}"] = coma(sum(N >> (s + 1) for s in range(S - 2)))
        r[f"etapas_{N}"] = str(S)
        r[f"etapas_mult_{N}"] = str(S - 2)
    r["espectros_100"] = coma(100e6 / 256 / 1e3, 1) + " mil"
    r["tramas_us_256"] = coma(256 / 100, 2) + " µs"
    r["lat_us_256"] = coma(FFT.latencia(256) / 100, 2) + " µs"
    # crecimiento
    c = crecimiento(256, "continua")
    r["crec_continua"] = coma(c[-1], 0)
    r["crec_blanco"] = coma(crecimiento(256, "blanco")[-1], 1)
    r["raiz_n_256"] = coma(math.sqrt(256), 0)
    r["dos_raiz2"] = coma(2 * math.sqrt(2), 3)
    r["sin_saturacion"] = "ninguna" if sin_saturacion(256) else "alguna"
    d, tot = saturaciones(256)
    r["sat_bins"] = coma(d)
    r["sat_total"] = coma(tot)
    r["sat_pct"] = coma(100 * d / tot, 1) + " %"
    # redondeo
    s = sesgo_redondeo()
    r["sesgo_par"] = coma(s["par"], 3)
    r["sesgo_arriba"] = coma(s["arriba"], 3)
    # ruido
    inj = inyectado(256)
    r["iny_0"] = coma(inj[0], 2)
    r["iny_ult"] = coma(inj[-1], 2)
    r["iny_teo_0"] = coma(sigma_etapa(256, 0), 2)
    for N in (64, 256, 1024):
        ps, pe = ruido(N)
        r[f"ruido_{N}"] = coma(pe, 2)
        r[f"ruido_teo_{N}"] = coma(ruido_teorico(N), 2)
        r[f"snr_{N}"] = db(10 * math.log10(ps / pe))
        r[f"snr_teo_{N}"] = db(10 * math.log10(ps / ruido_teorico(N)))
        ps2, pe2 = ruido(N, previa=True)
        r[f"snr_sin_{N}"] = db(10 * math.log10(ps2 / pe2))
        r[f"ruido_sin_{N}"] = coma(pe2, 1)
        r[f"ruido_sin_teo_{N}"] = coma(ruido_teorico(N, escala=False), 1)
    r["paso_escalada"] = db((snr(64) - snr(1024)) / 4, 2)
    r["paso_sin"] = db((snr(64, previa=True) - snr(1024, previa=True)) / 4, 2)
    r["snr_w12_256"] = db(snr(256, W=12))
    r["snr_w20_256"] = db(snr(256, W=20))
    # giros
    r["snr_t12"] = db(snr(256, T=12))
    r["snr_t14"] = db(snr(256, T=14))
    r["snr_t18"] = db(snr(256, T=18))
    # espectrómetro
    for N in (64, 256, 1024):
        r[f"sfdr_{N}"] = db(rango_tono(N))
    r["rango_teo"] = db(10 * math.log10(A16 ** 2 / ruido_teorico(256)))
    r["festoneo_rect"] = db(perdida_festoneo(False), 2)
    r["festoneo_hann"] = db(perdida_festoneo(True), 2)
    r["lateral_rect"] = db(lobulo_lateral(False))
    r["lateral_hann"] = db(lobulo_lateral(True))
    r["res_fs_256"] = coma(25e6 / 256 / 1e3, 1) + " kHz"
    # ruido de un ADC de 12 bits en la palabra de 16 frente al de la FFT
    adc = 2 * (2 ** 4) ** 2 / 12
    r["ruido_adc12"] = coma(adc, 1)
    r["ruido_adc12_256"] = coma(adc / 256, 2)
    r["cruce_adc12"] = coma(adc / ruido(256)[1], 0)
    # ejercicios
    r["ej_snr_512"] = db(10 * math.log10((A16 ** 2 / 2 / 512) / ruido_teorico(512)))
    r["ej_ruido_512"] = coma(ruido_teorico(512), 3)
    r["ej_bits_1024"] = str(16 + 10)
    r["ej_lat_1024"] = coma(FFT.latencia(1024))
    r["ej_lat_1024_us"] = coma(FFT.latencia(1024) / 200, 2) + " µs"
    r["ej_mem_1024"] = coma((2 * 1024 - 1) * 32)
    r["ej_mult_1024"] = coma(multiplicadores(1024)[0])
    r["ej_mult_r22_1024"] = coma(multiplicadores(1024)[1])
    r["ej_bin_df"] = coma(25e6 / 256, 1) + " Hz"
    r["ej_k_3mhz"] = coma(3e6 / (25e6 / 256), 2)
    r["ej_hann_rect"] = db(perdida_festoneo(True) - perdida_festoneo(False), 2)
    kk = 3e6 / (25e6 / 256)
    dl = kk - round(kk)
    r["ej_bin_3mhz"] = str(round(kk))
    r["ej_delta"] = coma(abs(dl), 2)
    r["ej_perd_rect"] = db(perdida(dl, False), 2)
    r["ej_perd_hann"] = db(perdida(dl, True), 2)
    r["ej_perd_dif"] = db(perdida(dl, True) - perdida(dl, False), 2)
    r["snr_sin_teo_1024"] = db(10 * math.log10((A16 ** 2 / 2 / 1024) / ruido_teorico(1024, escala=False)))
    r["ej_sig_512"] = ", ".join(coma(sigma_etapa(512, s), 3) for s in range(9))
    r["cota_giro"] = coma(A16 * (1 + math.sqrt(2) * 2.0 ** -17), 2)
    # síntesis: evidencia del banco
    ev = evidencia("28a-fft").get("sintesis", {})
    for fam, s in ev.items():
        if "recursos" in s:
            for rec, v in s["recursos"].items():
                r[f"{rec}_a_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        if s.get("fmax_mhz") and fam in ("ice40", "ecp5"):
            r[f"fmax_a_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
    k = ev.get("kria", {})
    if "wns_ns" in k:
        r["wns_a_kria"] = coma(k["wns_ns"], 2) + " ns"
        r["objetivo_a_kria"] = coma(k["objetivo_mhz"]) + " MHz"
    c0 = camino("28a-fft-ecp5-sin-q2")
    if c0:
        r["fmax_sin_q2"] = coma(c0["fmax"], 0) + " MHz"
        r["cq_sin_q2"] = coma(c0["cq"], 2) + " ns"
        r["total_sin_q2"] = coma(c0["logica"] + c0["rutado"], 1) + " ns"
    c1 = camino("28a-fft-ecp5")
    if c1:
        r["logica_ecp5"] = coma(c1["logica"], 1) + " ns"
        r["cq_ecp5"] = coma(c1["cq"], 2) + " ns"
        r["rutado_ecp5"] = coma(c1["rutado"], 1) + " ns"
    for sol, nom in (("28-e9-producto-3m", "e9"), ("28-e10-espectrometro", "e10")):
        es = evidencia(sol).get("sintesis", {})
        for fam in ("ecp5", "kria"):
            if "recursos" in es.get(fam, {}):
                for rec, v in es[fam]["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
            if es.get(fam, {}).get("fmax_mhz") and fam == "ecp5":
                r[f"fmax_{nom}_{fam}"] = coma(es[fam]["fmax_mhz"], 0) + " MHz"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
