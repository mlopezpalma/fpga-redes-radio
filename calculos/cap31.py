"""Cifras del capítulo 31 (efectos y síntesis de audio en tiempo real): {=cap31.clave}.

Todo sale de aquí: de los modelos bit a bit de hdl/31a-eco, hdl/31b-karplus, hdl/31c-clasificador y
soluciones/31-e9-pasatodo, del resultado del entrenamiento (hdl/31c-clasificador/red.json), de la evidencia del
banco (evidencia/*.json y evidencia/trazas/) o de NumPy. Las funciones las usan también figuras/31_graficas.py
y figuras/31_figuras.py.

Capacidades de memoria (hojas de datos; tabla del capítulo 2): iCE40 UP5K, 30 bloques de 4 kbit y 4 SPRAM de
256 kbit; ECP5 LFE5U-25, 56 de 18 kbit; Gowin GW2A-18, 46 de 18 kbit; K26, 144 de 36 kbit y 64 UltraRAM de 288 kbit.

Uso: python calculos/cap31.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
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

FS = 48000


def _modulo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta)
    m = importlib.util.module_from_spec(spec)
    sys.modules[nombre] = m
    spec.loader.exec_module(m)
    return m


ECO = _modulo("hdl/31a-eco/modelo.py", "modelo_31a")
KS = _modulo("hdl/31b-karplus/modelo.py", "modelo_31b")
CLA = _modulo("hdl/31c-clasificador/modelo.py", "modelo")          # entrena.py lo importa como «modelo»
ENT = _modulo("hdl/31c-clasificador/entrena.py", "entrena_31c")
AP = _modulo("soluciones/31-e9-pasatodo/modelo.py", "modelo_26e9")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 and float(s.replace(",", ".").replace(" ", "")) != 0 else "") + s


def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def traza(nombre):
    return json.loads((REPO / "evidencia" / "trazas" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- eco y peine
def t60(D, g, fs=FS):
    return 3 * D / (fs * math.log10(1 / abs(g)))


def peine(w, D, g):
    return 1 / np.sqrt(1 - 2 * g * np.cos(w * D) + g * g)


def respuesta_eco(D=100, g=0.5, n=450, amp=16384):
    return np.array(ECO.eco([amp] + [0] * (n - 1), D, ECO.q15(g)))


# ---------------------------------------------------------------- reverberación de Schroeder
SALA = {"largo": 10.0, "ancho": 7.0, "alto": 3.0, "alfa": 0.10}
PEINES = [1427, 1777, 1979, 2099]          # retardos en muestras, primos entre sí
PASATODOS = [(241, 0.7), (83, 0.7)]


def sabine(V, S, alfa):
    return 0.161 * V / (S * alfa)


def sala():
    a, b, c = SALA["largo"], SALA["ancho"], SALA["alto"]
    V, S = a * b * c, 2 * (a * b + a * c + b * c)
    return V, S, sabine(V, S, SALA["alfa"])


def g_peine(D, T60, fs=FS):
    return 10 ** (-3 * D / (fs * T60))


@lru_cache(maxsize=None)
def reverb(segundos=2.0, amp=8192):
    """Respuesta al impulso de cuatro peines (modelo de 31a) en paralelo y dos pasa todo (26.9) en serie."""
    T60 = sala()[2]
    n = int(segundos * FS)
    peines = [ECO.Eco(16, 12) for _ in PEINES]
    gs = [ECO.q15(g_peine(D, T60)) for D in PEINES]
    aps = [AP.Pasatodo(16, 12) for _ in PASATODOS]
    gap = [ECO.q15(g) for _, g in PASATODOS]
    h = np.zeros(n)
    for k in range(n):
        x = amp if k == 0 else 0
        s = sum(p.muestra(x, D, g) for p, D, g in zip(peines, PEINES, gs)) >> 2
        for a, (D, _), g in zip(aps, PASATODOS, gap):
            s = a.muestra(s, D, g)
        h[k] = s
    return h


def edc_db(h):
    e = np.cumsum((h ** 2)[::-1])[::-1]
    return 10 * np.log10(e / e[0] + 1e-30)


def t60_medido(h, desde=-5, hasta=-35):
    """T60 de la curva de Schroeder: recta entre -5 y -35 dB, extrapolada a -60 dB."""
    e = edc_db(h)
    t = np.arange(len(h)) / FS
    m = (e <= desde) & (e >= hasta)
    pend = np.polyfit(t[m], e[m], 1)[0]
    return -60 / pend


# ---------------------------------------------------------------- compresor
def compresor(L, T, R):
    return np.where(L <= T, L, T + (L - T) / R)


def envolvente(x, k):
    """Detector de pico con alfa = 2^-k, en coma flotante (la versión entera es un desplazamiento)."""
    e, out = 0.0, []
    for v in x:
        e += (abs(v) - e) / 2 ** k
        out.append(e)
    return np.array(out)


# ---------------------------------------------------------------- Karplus-Strong
G_KS = 65274            # 0,996 en Q0.16
D_KS = 100


@lru_cache(maxsize=None)
def nota(D=D_KS, g=G_KS, segundos=2.0):
    return np.array(KS.nota(D, g, int(segundos * FS)), dtype=float)


def f0_ks(D, fs=FS):
    return fs / (D - 0.5)


def d_para(f, fs=FS):
    return int(round(fs / f + 0.5))


def cents(f, fref):
    return 1200 * math.log2(f / fref)


def tau_armonico(k, D=D_KS, g=G_KS / 65536, fs=FS):
    f0 = f0_ks(D, fs)
    return -1 / (f0 * math.log(g * math.cos(math.pi * k * f0 / fs)))


def decaimiento_medido(k, D=D_KS, g=G_KS, segundos=2.0, ventana=4096, salto=1024):
    """Constante de tiempo del armónico k medida en el modelo: recta al log de su amplitud (ventana de Hann)."""
    y = nota(D, g, segundos)
    f0 = f0_ks(D)
    win = np.hanning(ventana)
    ts, amps = [], []
    for i in range(D + 200, len(y) - ventana, salto):
        X = np.abs(np.fft.rfft(y[i:i + ventana] * win))
        b = int(round(k * f0 * ventana / FS))
        amps.append(X[b - 2:b + 3].max())
        ts.append((i + ventana / 2) / FS)
    ts, a = np.array(ts), 20 * np.log10(np.array(amps) + 1e-9)
    m = a > a.max() - 30                       # los 30 dB primeros, antes de la zona muerta
    m &= np.cumprod(m).astype(bool)
    if m.sum() < 4:
        m[:4] = True
    pend = np.polyfit(ts[m], a[m], 1)[0]       # dB/s
    return -20 / (pend * math.log(10)), ts, a


# ---------------------------------------------------------------- clasificador
def mitchell_error(m):
    return np.log2(1 + m) - m


@lru_cache(maxsize=None)
def red():
    return json.loads((REPO / "hdl" / "31c-clasificador" / "red.json").read_text(encoding="utf-8"))


@lru_cache(maxsize=None)
def prueba():
    X, y, _ = ENT.conjunto(500, ENT.SEMILLA + 1)
    return X, y


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # eco
    r["t60_ej"] = coma(t60(4800, 0.5)) + " s"
    r["t60_ej_07"] = coma(t60(4800, 0.7)) + " s"
    r["pico_05"] = coma(20 * math.log10(1 / (1 - 0.5))) + " dB"
    r["valle_05"] = coma(20 * math.log10(1 / (1 + 0.5))) + " dB"
    r["pico_09"] = coma(20 * math.log10(1 / (1 - 0.9))) + " dB"
    r["valle_09"] = coma(20 * math.log10(1 / (1 + 0.9))) + " dB"
    h = respuesta_eco()
    r["ecos_imp"] = ", ".join(coma(int(h[100 * k])) for k in range(5))
    r["eco_ms_aw12"] = coma(4095 / FS * 1000, 1) + " ms"
    r["bits_aw12"] = coma(4096 * 16) + " bits"
    bits_1s = 16 * FS
    r["bits_1s"] = coma(bits_1s) + " bits"
    r["bloques18_1s"] = coma(math.ceil(bits_1s / (1024 * 18)))
    r["ebr_up5k_kbit"] = coma(30 * 4) + " kbit"
    r["spram_up5k_kbit"] = coma(4 * 256) + " kbit"
    r["ecp5_kbit"] = coma(56 * 18) + " kbit"
    r["ms_ebr_up5k"] = coma(30 * 4096 / 16 / FS * 1000, 0) + " ms"
    r["s_ecp5"] = coma(56 * 18 * 1024 / 16 / FS, 2) + " s"
    r["s_spram"] = coma(4 * 256 * 1024 / 16 / FS, 2) + " s"
    r["periodo_muestra"] = coma(1e6 / FS, 1) + " µs"
    r["bloque_ms"] = coma(256 / FS * 1000, 1) + " ms"
    r["f_5cents"] = coma(FS / (866 / 5), 0) + " Hz"
    r["ciclos_muestra_100"] = coma(int(100e6 / FS))
    # sala y reverberación
    V, S, T = sala()
    r["sala_v"] = coma(V, 0) + " m³"
    r["sala_s"] = coma(S, 0) + " m²"
    r["sala_alfa"] = coma(SALA["alfa"], 2)
    r["sala_t60"] = coma(T) + " s"
    r["sabine_k"] = coma(24 * math.log(10) / 343, 3)
    for D in PEINES:
        r[f"g_peine_{D}"] = coma(g_peine(D, T), 3)
    r["peines"] = ", ".join(coma(D) for D in PEINES)
    r["peines_ms"] = ", ".join(coma(D / FS * 1000, 1) for D in PEINES)
    hr = reverb()
    r["rev_t60_med"] = coma(t60_medido(hr)) + " s"
    r["rev_err"] = coma(abs(t60_medido(hr) / T - 1) * 100, 0) + " %"
    picos = np.flatnonzero(np.abs(hr[:FS // 10]) > 0)
    r["rev_ecos_100ms"] = coma(int(len(picos)))
    r["ap_d"] = " y ".join(coma(D) for D, _ in PASATODOS)
    # compresor
    r["comp_sal"] = coma(float(compresor(np.array(-8.0), -20, 4)), 0) + " dBFS"
    r["comp_g"] = coma(float(compresor(np.array(-8.0), -20, 4)) + 8, 0) + " dB"
    for k in (6, 12):
        tau = 2 ** k / FS
        r[f"tau_k{k}"] = coma(tau * 1000, 2) + " ms"
        r[f"tau_k{k}_exacta"] = coma(-1 / (FS * math.log(1 - 2.0 ** -k)) * 1000, 2) + " ms"
    # Karplus-Strong
    r["ks_d"] = coma(D_KS)
    r["ks_g"] = coma(G_KS / 65536, 4)
    r["ks_f0"] = coma(f0_ks(D_KS)) + " Hz"
    y = nota()
    v = y[2000:12000] - y[2000:12000].mean()
    ac = np.array([np.dot(v[:-k], v[k:]) for k in range(80, 120)])
    kk = int(np.argmax(ac)) + 80
    a, b, c = ac[kk - 81], ac[kk - 80], ac[kk - 79]
    per = kk + 0.5 * (a - c) / (a - 2 * b + c)
    r["ks_periodo_med"] = coma(per, 2)
    r["ks_f0_med"] = coma(FS / per) + " Hz"
    d440 = d_para(440)
    r["d_440"] = coma(d440)
    r["f_440"] = coma(f0_ks(d440)) + " Hz"
    r["cents_440"] = coma(cents(f0_ks(d440), 440), 1) + " cents"
    d2k = d_para(2000)
    r["d_2k"] = coma(d2k)
    r["cents_2k"] = coma(600 * math.log2((d2k + 0.5) / (d2k - 0.5)) / 1, 0) + " cents"
    for k in (1, 5, 10):
        r[f"t60_k{k}"] = coma(6.908 * tau_armonico(k)) + " s"
        r[f"t60_k{k}_med"] = coma(6.908 * decaimiento_medido(k)[0]) + " s"
    largo = np.abs(nota(segundos=4.0))
    cero = next(i for i in range(len(largo)) if largo[i:].max() == 0)
    r["ks_muere"] = coma(cero / FS) + " s"
    r["ks_pico"] = coma(int(largo[:D_KS].max()))
    r["ks_zona"] = coma(1 / (2 * (1 - G_KS / 65536)), 0)
    # clasificador
    rr = red()
    r["acc_flot"] = coma(rr["exactitud_flotante"] * 100, 1) + " %"
    r["acc_ent"] = coma(rr["exactitud_entera"] * 100, 1) + " %"
    r["coinciden"] = coma(rr["coinciden"] * 100, 1) + " %"
    r["n_param"] = coma(rr["parametros"])
    r["n_entr"] = coma(rr["tramas"]["entrenamiento"])
    r["n_prueba"] = coma(rr["tramas"]["prueba"])
    r["s1"] = coma(rr["S1"])
    for k, v in rr["escalas"].items():
        r[f"esc_{k}"] = coma(v)
    r["errores_ent"] = coma(int(round((1 - rr["exactitud_entera"]) * rr["tramas"]["prueba"])))
    conf = rr["confusion_entera"]
    for i in range(4):
        for j in range(4):
            r[f"conf_{i}{j}"] = coma(conf[i][j])
    r["trama_ms"] = coma(CLA.N / FS * 1000, 1) + " ms"
    m = np.linspace(0, 1, 100001)
    e = mitchell_error(m)
    r["mitchell_max"] = coma(float(e.max()), 4)
    r["mitchell_m"] = coma(float(m[np.argmax(e)]), 3)
    r["mitchell_paso_db"] = coma(20 * math.log10(2) / 8) + " dB"
    r["mitchell_db"] = coma(float(e.max()) * 20 * math.log10(2)) + " dB"
    r["brillo_1k"] = coma(2 * math.sin(math.pi * 1000 / FS), 3)
    r["brillo_1k_oct"] = coma(math.log2(2 * math.sin(math.pi * 1000 / FS)), 2)
    r["cresta_seno"] = coma(math.pi / 2, 2)
    r["cresta_ruido"] = coma(math.sqrt(math.pi * math.log(CLA.N)), 2)
    r["cresta_ruido_oct"] = coma(math.log2(math.sqrt(math.pi * math.log(CLA.N))), 2)
    r["cresta_seno_oct"] = coma(math.log2(math.pi / 2), 2)
    X, yv = prueba()
    for c, nom in enumerate(CLA.CLASES):
        r[f"f3_{nom}"] = coma(float(np.median(X[yv == c, 3])), 0)
        r[f"f2_{nom}"] = coma(float(np.median(X[yv == c, 2])), 0)
    # ejercicios
    D5 = int(round(0.35 * FS))
    r["ej5_d"] = coma(D5)
    r["ej5_aw"] = coma(math.ceil(math.log2(D5 + 1)))
    r["ej5_bits"] = coma(D5 * 16) + " bits"
    r["ej5_bloques"] = coma(math.ceil(D5 * 16 / (1024 * 18)))
    r["ej5_bloques_pot2"] = coma(math.ceil((1 << math.ceil(math.log2(D5 + 1))) * 16 / (1024 * 18)))
    r["ej5_g"] = coma(g_peine(D5, 2.0), 3)
    V6, S6 = 8 * 6 * 3, 2 * (8 * 6 + 8 * 3 + 6 * 3)
    T6 = sabine(V6, S6, 0.2)
    r["ej6_v"], r["ej6_s"], r["ej6_t60"] = coma(V6) + " m³", coma(S6) + " m²", coma(T6) + " s"
    r["ej6_g1427"], r["ej6_g2099"] = coma(g_peine(1427, T6), 3), coma(g_peine(2099, T6), 3)
    r["ej7_sal"] = coma(float(compresor(np.array(-6.0), -24, 3)), 0) + " dBFS"
    r["ej7_g"] = coma(float(compresor(np.array(-6.0), -24, 3)) + 6, 0) + " dB"
    r["ej7_tau"] = coma(2 ** 8 / FS * 1000, 2) + " ms"
    for f, nom in ((110.0, "la2"), (329.63, "mi4")):
        D = d_para(f)
        r[f"ej8_d_{nom}"] = coma(D)
        r[f"ej8_f_{nom}"] = coma(f0_ks(D)) + " Hz"
        r[f"ej8_c_{nom}"] = coma(cents(f0_ks(D), f), 1) + " cents"
    r["ej8_t60"] = coma(6.908 * tau_armonico(1, D=d_para(110.0), g=0.998)) + " s"
    A11 = 300000
    r["ej11_k"] = coma(A11.bit_length() - 1)
    r["ej11_m"] = coma(A11 / 2 ** (A11.bit_length() - 1) - 1, 4)
    r["ej11_l"] = coma(CLA.log2m(A11))
    r["ej11_exacto"] = coma(8 * math.log2(A11), 2)
    r["ej11_err"] = coma(8 * math.log2(A11) - CLA.log2m(A11), 2)
    r["ej11_brillo"] = coma(2 * math.sin(math.pi * 2000 / FS), 3)
    r["ej11_f1_teo"] = coma(8 * math.log2(2 * math.sin(math.pi * 2000 / FS)), 1)
    tono = [int(round(10000 * math.sin(2 * math.pi * 2000 * n / FS + 0.3))) for n in range(CLA.N)]
    ft = CLA.rasgos_trama(tono, tono[-1])
    r["ej11_f"] = ", ".join(coma(v) for v in ft)
    r["ej11_z_teo"] = coma(2 * 2000 * CLA.N / FS / 2, 1)
    # latencias, de las trazas
    t = traza("31c-clasificador-cierre")
    ci, vs = t["datos"]["cierra"].index(1), t["datos"]["val_sal"].index(1)
    r["ciclos_red"] = coma(vs - ci)
    te = traza("31a-eco-arranque")
    ve, vs = te["datos"]["val_ent"].index(1), te["datos"]["val_sal"].index(1)
    r["lat_eco"] = coma(vs - ve)
    tk = traza("31b-karplus-arranque")
    ve, vs = tk["datos"]["val_ent"].index(1), tk["datos"]["val_sal"].index(1)
    r["lat_ks"] = coma(vs - ve)
    # síntesis
    for d, nom in (("31a-eco", "a"), ("31b-karplus", "b"), ("31c-clasificador", "c")):
        try:
            ev = evidencia(d)["sintesis"]
        except (FileNotFoundError, KeyError):
            continue
        for fam, s in ev.items():
            if s.get("fmax_mhz") and fam in ("ice40", "ecp5", "kria"):
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            for rec, v in s.get("recursos", {}).items():
                r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        k26 = ev.get("kria", {})
        if "wns_ns" in k26:
            r[f"wns_{nom}_kria"] = coma(k26["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k26["objetivo_mhz"]) + " MHz"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
