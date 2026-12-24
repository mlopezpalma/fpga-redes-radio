"""Cifras del capítulo 50 (Proyecto: un receptor completo, ADS-B): {=cap50.clave}.

Todo sale del modelo bit a bit de hdl/50a-adsb (Monte Carlo con semillas fijas y la grabación libre modes1.bin
de dump1090), del decodificador del PC (hdl/50a-adsb/pc/decodifica.py) o de la evidencia del banco.
figuras/50_graficas.py y figuras/50_figuras.py importan las funciones de aquí.

Uso: python calculos/cap50.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import functools
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
DIS = REPO / "hdl" / "50a-adsb"


def _carga(nombre, ruta):
    spec = importlib.util.spec_from_file_location(nombre, ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


M = _carga("modelo_50a_adsb", DIS / "modelo.py")
sys.path.insert(0, str(DIS / "pc"))
D = _carga("decodifica_50a", DIS / "pc" / "decodifica.py")

FS = 2_000_000
A = 200                 # amplitud de los pulsos en las curvas de Monte Carlo


def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


SUP = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")


def sci(v, dec=1):
    """1,2 · 10⁻³, con exponente en superíndice Unicode."""
    m, e = f"{v:.{dec}e}".split("e")
    return m.replace(".", ",") + " · 10" + str(int(e)).translate(SUP)


def cien(v, dec=1):
    return coma(100 * v, dec) + " %"


def sigma_de(rho_db, a=A):
    """ρ = A²/(2σ²): potencia del pulso entre la potencia del ruido complejo."""
    return a / math.sqrt(2 * 10 ** (rho_db / 10))


# ---------------------------------------------------------------- magnitud
def error_magnitud(theta):
    """Error relativo de max + min/2 frente a |z| para un ángulo theta (radianes)."""
    c, s = np.abs(np.cos(theta)), np.abs(np.sin(theta))
    return np.maximum(c, s) + np.minimum(c, s) / 2 - 1


# ---------------------------------------------------------------- bits
def pb_teoria(rho_db):
    return 0.5 * np.exp(-10 ** (np.asarray(rho_db) / 10) / 2)


@functools.lru_cache(None)
def pb_modelo(rho_db, n=400_000, semilla=45, exacta=False):
    """Tasa de error de bit PPM: dos muestras por bit, una con pulso. Magnitud del modelo (enteros) o exacta."""
    rng = np.random.default_rng(semilla)
    s = sigma_de(rho_db)
    fase = np.exp(1j * rng.uniform(0, 2 * np.pi, n))
    z1 = A * fase + s * (rng.standard_normal(n) + 1j * rng.standard_normal(n))
    z0 = s * (rng.standard_normal(n) + 1j * rng.standard_normal(n))
    if exacta:
        return float(np.mean(np.abs(z0) >= np.abs(z1)))
    m1 = M.magnitudes(np.round(z1.real), np.round(z1.imag))
    m0 = M.magnitudes(np.round(z0.real), np.round(z0.imag))
    return float(np.mean(m0 >= m1))          # el bit sale mal si la mitad sin pulso no es menor


# ---------------------------------------------------------------- mensajes
@functools.lru_cache(None)
def mensajes_modelo(rho_db, n=400, semilla=45, k=M.K):
    """Fracción de DF17 al azar que el modelo entrega con síndrome cero e iguales a los enviados."""
    gen = np.random.default_rng(semilla)
    env = [M.mensaje_aleatorio(gen) for _ in range(n)]
    i, q, _ = M.senal(env, amplitud=A, sigma=sigma_de(rho_db), semilla=semilla, hueco=(60, 120))
    r = M.recibe_vec(i, q, k=k)
    buenos = {f"{msg:028X}" for _, msg, lg, s in r if s == 0 and lg}
    return sum(h in buenos for h in env) / n


@functools.lru_cache(None)
def deteccion_modelo(rho_db, n=400, semilla=45, k=M.K):
    """Fracción de preámbulos que el detector marca en su muestra exacta (la 15 del preámbulo)."""
    gen = np.random.default_rng(semilla)
    env = [M.mensaje_aleatorio(gen) for _ in range(n)]
    i, q, inicios = M.senal(env, amplitud=A, sigma=sigma_de(rho_db), semilla=semilla, hueco=(60, 120))
    det = set(M.detecciones(M.magnitudes(i, q), k=k).tolist())
    return sum((t + 15) in det for t in inicios) / n


def pmsg_teoria(rho_db, nbits=112):
    return (1 - pb_teoria(rho_db)) ** nbits


# ---------------------------------------------------------------- falsas alarmas
@functools.lru_cache(None)
def falsas(k, umbral=0, n=2_000_000, sigma=10.0, semilla=7):
    """Detecciones por segundo con ruido solo (n muestras = n/2e6 s): total y solo con la condición de forma."""
    rng = np.random.default_rng(semilla)
    i = np.round(sigma * rng.standard_normal(n)).astype(int)
    q = np.round(sigma * rng.standard_normal(n)).astype(int)
    m = M.magnitudes(i, q)
    return len(M.detecciones(m, umbral=umbral, k=k)) * FS / n


@functools.lru_cache(None)
def p_forma(n=2_000_000, semilla=8):
    """Probabilidad medida de la condición de forma sobre ruido continuo."""
    rng = np.random.default_rng(semilla)
    m = rng.rayleigh(1.0, n)
    v = [m[c:n - 15 + c] for c in range(10)]
    f = (v[0] > v[1]) & (v[2] > v[1]) & (v[2] > v[3]) & (v[7] > v[6]) & (v[7] > v[8]) & (v[9] > v[8])
    return float(np.mean(f))


@functools.lru_cache(None)
def mensajes_desfase(tau, rho_db=16.0, n=300, semilla=46, k=M.K):
    """Fracción de mensajes buenos cuando la trama llega tau muestras tarde (0 ≤ tau < 1): cada muestra es la
    media de la envolvente en su intervalo, así que un pulso se reparte (1 − tau, tau) entre dos muestras."""
    gen = np.random.default_rng(semilla)
    env = [M.mensaje_aleatorio(gen) for _ in range(n)]
    sub = 20
    z = []
    for h in env:
        fase = np.exp(1j * gen.uniform(0, 2 * np.pi))
        c = [0] * 80 + M.chips(h) + [0] * 80
        z.append(np.repeat(np.array(c, float), sub) * fase)
    z = np.concatenate(z) * A
    d = int(round(tau * sub))
    z = np.concatenate([np.zeros(d), z])[:len(z)]
    z = z[:len(z) // sub * sub].reshape(-1, sub).mean(axis=1)
    sg = sigma_de(rho_db)
    z = z + sg * (gen.standard_normal(len(z)) + 1j * gen.standard_normal(len(z)))
    r = M.recibe_vec(np.round(z.real).astype(int), np.round(z.imag).astype(int), k=k)
    buenos = {f"{msg:028X}" for _, msg, lg, s_ in r if s_ == 0 and lg}
    return sum(h in buenos for h in env) / n


def razones_dentro(n=300, semilla=3):
    """3p/(2s) en todas las ventanas que caen enteras dentro de los datos de mensajes limpios (A = 1)."""
    gen = np.random.default_rng(semilla)
    r = []
    for _ in range(n):
        c = M.chips(M.mensaje_aleatorio(gen))[16:]
        for t in range(len(c) - 15):
            v = c[t:t + 16]
            p = sum(v[k] for k in M.PULSOS)
            s_ = sum(v[k] for k in M.SILENCIO)
            r.append(3 * p / (2 * s_))
    return np.array(r)


# ---------------------------------------------------------------- CRC
def sindromes_un_bit(nbits=112):
    """Síndrome de un error en cada posición: el resto del vector de error entre G(x)."""
    return [M.resto([1 if j == k else 0 for j in range(nbits)]) for k in range(nbits)]


# ---------------------------------------------------------------- grabación
@functools.lru_cache(None)
def grabacion():
    i, q = M.lee_grabacion()
    r = M.recibe_vec(i, q)
    m = M.magnitudes(i, q)
    n = len(m)
    pos = []
    for t in range(15, n - 240):           # cota: probar la decisión en cada muestra
        nb = 112 if m[t + 1] > m[t + 2] else 56
        bits = [int(x) for x in (m[t + 1:t + 1 + 2 * nb:2] > m[t + 2:t + 2 + 2 * nb:2])]
        if M.resto(bits) == 0:
            pos.append(t)
    cota = [t for j, t in enumerate(pos) if j == 0 or t - pos[j - 1] > 3]
    buenos = [(fin, f"{msg >> (0 if lg else 56):0{28 if lg else 14}X}") for fin, msg, lg, s in r if s == 0]
    filas, aviones = D.decodifica([h for _, h in buenos])
    return {"i": i, "q": q, "m": m, "r": r, "buenos": buenos, "cota": cota, "filas": filas, "aviones": aviones}


def evidencia(nombre):
    p = REPO / "evidencia" / f"{nombre}.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


def cifras():
    r = {}
    # formato
    r["tchip"] = "0,5 µs"
    r["fs"] = "2 MS/s"
    # magnitud
    th = np.linspace(0, np.pi / 2, 200001)
    e = error_magnitud(th)
    r["mag_max"] = cien(e.max())
    r["mag_ang"] = coma(math.degrees(math.atan(0.5)), 2) + "°"
    r["mag_45"] = cien(error_magnitud(np.pi / 4))
    r["mag_media"] = cien(e.mean())
    r["mag_cota"] = coma(math.sqrt(5) / 2, 4)
    r["mag_db"] = coma(20 * math.log10(math.sqrt(5) / 2), 2) + " dB"
    # forma
    r["p_forma_teo"] = cien((5 / 24) ** 2, 2)
    r["p_forma_med"] = cien(p_forma(), 2)
    r["forma_por_s"] = coma(FS * (5 / 24) ** 2 / 1000, 0) + " mil"
    for k in (1, 2, 3, 4, 5, 6):
        r[f"falsas_k{k}"] = coma(falsas(k), 0)
    r["falsas_k4_ms"] = coma(falsas(4) / 1000, 2)
    r["aborto_k4"] = cien(falsas(4) * 224 / FS, 2)
    r["razon_max_dentro"] = coma(float(razones_dentro().max()), 1)
    r["lambda4"] = coma(299_792_458 / 1.09e9 / 4 * 100, 2) + " cm"
    r["falsas_k4_hora"] = sci(falsas(4) * 3600 * 2 ** -24)
    for tau in (0.0, 0.25, 0.5):
        r[f"desfase_{int(tau * 100)}"] = cien(mensajes_desfase(tau))
    taus = np.arange(0, 1, 0.05)
    r["desfase_medio"] = cien(float(np.mean([mensajes_desfase(round(float(t), 2)) for t in taus])), 0)
    r["tau_critico"] = coma((1 - math.sqrt(10 ** ((rho_para(0.9) - 16) / 10))) / 2, 2)
    r["rho_ef_25"] = coma(10 * math.log10((1 - 2 * 0.25) ** 2), 1) + " dB"
    r["falsas_ratio_34"] = coma(falsas(3) / falsas(4), 0)
    r["aborto_k3"] = cien(falsas(3) * 224 / FS, 1)
    r["falsas_k3_dia"] = coma(falsas(3) * 86400 * 2 ** -24, 2)
    r["falsas_k3_hora"] = sci(falsas(3) * 3600 * 2 ** -24)
    # bits y mensajes
    for rho in (6, 8, 10, 12):
        r[f"pb_teo_{rho}"] = sci(pb_teoria(rho))
        r[f"pb_mod_{rho}"] = sci(pb_modelo(rho))
    r["pb_db_perdida"] = coma(pb_perdida(), 1) + " dB"
    for rho in (8, 10, 12, 14):
        r[f"pmsg_teo_{rho}"] = cien(pmsg_teoria(rho))
        r[f"pmsg_mod_{rho}"] = cien(mensajes_modelo(rho))
    for rho in (10, 12, 14, 16):
        for k in (3, 4):
            r[f"pdet_k{k}_{rho}"] = cien(deteccion_modelo(rho, k=k))
        r[f"pmsg_k3_{rho}"] = cien(mensajes_modelo(rho, k=3))
    r["pmsg_mod_16"] = cien(mensajes_modelo(16))
    r["rho_90"] = coma(rho_para(0.9), 1) + " dB"
    # ejercicios
    for b in (0.25,):
        r["ej1_max"] = cien(math.sqrt(1 + b * b) - 1, 2)
        r["ej1_45"] = cien((1 + b) / math.sqrt(2) - 1, 2)
        r["ej1_ang"] = coma(math.degrees(math.atan(b)), 2) + "°"
    r["ej6_pb"] = sci(pb_teoria(10), 2)
    r["ej6_p112"] = cien(pmsg_teoria(10, 112))
    r["ej6_p56"] = cien(pmsg_teoria(10, 56))
    r["ej7_max_s"] = coma(int(1e6 // 120))
    r["ej7_muestras"] = coma(2 * 120)
    r1, r2 = -2 * math.log(2e-2), -2 * math.log(2e-4)
    r["ej3_rho1"] = coma(10 * math.log10(r1), 2) + " dB"
    r["ej3_rho2"] = coma(10 * math.log10(r2), 2) + " dB"
    r["ej3_dif"] = coma(10 * math.log10(r2 / r1), 2) + " dB"
    x, d = 2, 1
    while x != 1:
        x <<= 1
        if x >> 24:
            x ^= M.G
        d += 1
        if d > 1 << 25:
            break
    r["ej5_periodo"] = coma(d)
    sb = sindromes_un_bit()
    tabla = set(sb)
    pares = [(a_, b_) for a_ in range(112) for b_ in range(a_ + 1, 112)]
    malos = sum((sb[a_] ^ sb[b_]) in tabla for a_, b_ in pares)
    r["ej10_pares"] = coma(len(pares))
    r["ej10_mal"] = coma(malos)
    r["ej10_mal_pc"] = cien(malos / len(pares), 1)
    r["ej11_bytes_s"] = coma(115_200 // 10)
    r["ej11_msg_s"] = coma(115_200 // 10 // 31)
    # traza
    t = json.loads((REPO / "evidencia" / "trazas" / "50a-adsb-preambulo.json").read_text(encoding="utf-8"))["datos"]
    r["traza_det"] = str(t["det"].index(1))
    r["traza_pulso"] = str(next(k for k, v in enumerate(t["mag"]) if v and v > 100))
    r["traza_val"] = str(t["msg_val"].index(1))
    r["traza_fin"] = str(t["datos"].index(0, t["datos"].index(1)))
    # CRC
    s = sindromes_un_bit()
    r["sind_distintos"] = str(len(set(s)))
    r["sind_cero"] = str(sum(1 for x in s if x == 0))
    r["p_no_detecta"] = sci(2 ** -24)
    r["dos_24"] = coma(2 ** 24)
    # grabación
    g = grabacion()
    r["grab_muestras"] = coma(len(g["i"]))
    r["grab_ms"] = coma(len(g["i"]) / FS * 1000, 1) + " ms"
    r["grab_mediana"] = coma(int(np.median(g["m"])))
    r["umbral"] = str(M.UMBRAL)
    r["umbral_sobre"] = coma(M.UMBRAL / 4 / max(1, float(np.median(g["m"]))), 0)
    r["grab_mensajes"] = str(len(g["r"]))
    r["grab_buenos"] = str(len(g["buenos"]))
    r["grab_cota"] = str(len(g["cota"]))
    r["grab_frac"] = cien(len(g["buenos"]) / len(g["cota"]), 0)
    r["grab_df11"] = str(sum(1 for f in g["filas"] if f["df"] == 11))
    r["grab_df17"] = str(sum(1 for f in g["filas"] if f["df"] in (17, 18)))
    r["grab_pos"] = str(sum(1 for f in g["filas"] if "posicion" in f))
    (icao, av), = g["aviones"].items()
    r["grab_icao"] = icao
    r["grab_indicativo"] = av["indicativo"]
    alts = [f["altitud"] for f in g["filas"] if f.get("altitud") is not None]
    r["grab_alt_max"] = coma(max(alts)) + " ft"
    r["grab_alt_min"] = coma(min(alts)) + " ft"
    r["grab_alt_max_m"] = coma(round(max(alts) * 0.3048)) + " m"
    la = [p[0] for p in av["pos"]]
    lo = [p[1] for p in av["pos"]]
    r["grab_lat"] = coma(la[0], 4) + "°"
    r["grab_lon"] = coma(lo[0], 4) + "°"
    r["grab_lat_fin"] = coma(la[-1], 4) + "°"
    r["grab_lon_fin"] = coma(lo[-1], 4) + "°"
    km = 6371 * math.radians(math.hypot(la[-1] - la[0], (lo[-1] - lo[0]) * math.cos(math.radians(la[0]))))
    r["grab_km"] = coma(km, 1) + " km"
    # CPR
    r["dlat_par"] = coma(360 / 60, 0) + "°"
    r["dlat_impar"] = coma(360 / 59, 4) + "°"
    r["res_global_m"] = coma(360 / 2 ** 17 * 111_195, 0) + " m"
    r["res_lat_m"] = coma(360 / 60 / 2 ** 17 * 111_195, 1) + " m"
    for nombre, lat in (("madrid", 40.4168), ("coruna", 43.3623), ("tenerife", 28.4636), ("ecuador", 0.0)):
        r[f"nl_{nombre}"] = str(D.nl(lat))
    r["res_lon_madrid_m"] = coma(360 / D.nl(40.4168) / 2 ** 17 * 111_195 * math.cos(math.radians(40.4168)), 1) + " m"
    ej = D.posicion_global(D.cpr(D.campos("8D40621D58C382D690C8AC2863A7")["me"]),
                           D.cpr(D.campos("8D40621D58C386435CC412692AD6")["me"]), True)
    r["ej_lat"] = coma(ej[0], 5) + "°"
    r["ej_lon"] = coma(ej[1], 5) + "°"
    me_e = D.campos("8D40621D58C382D690C8AC2863A7")["me"]
    me_o = D.campos("8D40621D58C386435CC412692AD6")["me"]
    _, lat_e, lon_e = D.cpr(me_e)
    _, lat_o, lon_o = D.cpr(me_o)
    r["ej_lat_e"] = coma(lat_e, 5)
    r["ej_lat_o"] = coma(lat_o, 5)
    r["ej_j"] = str(math.floor(59 * lat_e - 60 * lat_o + 0.5))
    r["ej_nl"] = str(D.nl(ej[0]))
    r["ej_alt"] = coma(D.altitud(me_e)) + " ft"
    # síntesis
    ev = evidencia("50a-adsb").get("sintesis", {})
    for fam, s_ in ev.items():
        for rec, v in s_.get("recursos", {}).items():
            r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        if s_.get("fmax_mhz") and fam in ("ice40", "ecp5"):
            r[f"fmax_{fam}"] = coma(s_["fmax_mhz"], 0) + " MHz"
            r[f"canales_{fam}"] = coma(int(s_["fmax_mhz"] * 1e6 // FS))
    k26 = ev.get("kria", {})
    if "wns_ns" in k26:
        r["wns_kria"] = coma(k26["wns_ns"], 2) + " ns"
        r["objetivo_kria"] = coma(k26["objetivo_mhz"]) + " MHz"
    return r


def pb_perdida():
    """Cuánta ρ más pide la magnitud max + min/2 para la misma P_b = 10⁻³ (interpolación en dB)."""
    def rho_para_pb(f, objetivo=1e-3):
        xs = np.arange(8.0, 14.01, 0.25)
        ys = np.array([f(x) for x in xs])
        return float(np.interp(np.log10(objetivo), np.log10(ys[::-1]), xs[::-1]))
    return rho_para_pb(lambda x: pb_modelo(round(x, 2))) - rho_para_pb(lambda x: pb_modelo(round(x, 2), exacta=True))


def rho_para(p, nbits=112):
    """ρ (dB) a la que la teoría da una probabilidad p de mensaje sin errores."""
    xs = np.linspace(4, 20, 3201)
    return float(xs[np.argmax(pmsg_teoria(xs, nbits) >= p)])


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
