"""Cifras del capítulo 51 (Redes neuronales para hardware): {=cap51.clave}.

Todo sale de aquí: de la red de dígitos entrenada por hdl/51a-neurona/entrena.py (red.json y
datos/digitos.npz), del modelo bit a bit de 51a (modelo.py), de NumPy y SciPy, y de la evidencia
del banco (evidencia/51a-neurona.json y soluciones). Las funciones las usan también
figuras/51_graficas.py y figuras/51_figuras.py.

Uso: python calculos/cap51.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import importlib.util
import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from scipy import integrate, optimize, stats

sys.dont_write_bytecode = True

REPO = Path(__file__).resolve().parents[1]
DIS = REPO / "hdl" / "51a-neurona"


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_" + ruta.name.replace("-", "_"), ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


NEU = _modelo(DIS)


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 and float(s.replace(",", ".").replace(" ", "")) != 0 else "") + s


def db(v, dec=1):
    return coma(v, dec) + " dB"


def pct(v, dec=1):
    return coma(100 * v, dec) + " %"


def cient(v, dec=1):
    """3,1·10⁻⁵"""
    e = int(math.floor(math.log10(abs(v))))
    m = v / 10 ** e
    sup = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")
    return f"{coma(m, dec)}·10{str(e).translate(sup)}"


# ---------------------------------------------------------------- la red real
@lru_cache(None)
def red():
    r = json.loads((DIS / "red.json").read_text())
    for k in ("W1", "b1", "W2", "b2"):
        r[k] = np.array(r[k])
    return r


@lru_cache(None)
def datos():
    d = np.load(DIS / "datos" / "digitos.npz")
    orden = np.random.default_rng(46).permutation(len(d["y"]))
    X, y = d["X"][orden].astype(float) / 16.0, d["y"][orden].astype(int)
    return X[:1200], y[:1200], X[1200:], y[1200:]


def adelante(X, W1, b1, W2, b2, qx=None, qh=None):
    """Red en coma flotante; qx, qh: funciones que cuantifican entradas y capa oculta."""
    x = qx(X) if qx else X
    h = np.maximum(x @ W1.T + b1, 0)
    h = qh(h) if qh else h
    return np.argmax(h @ W2.T + b2, 1)


def q_sim(W, b, k=None):
    """Pesos simétricos de b bits (s = c/(2^(b-1) − 1), c = max|W| o k·σ con recorte);
    b = 1: α·signo(W), α = E|W|."""
    if b == 1:
        return np.abs(W).mean() * np.where(W >= 0, 1.0, -1.0)
    lim = 2 ** (b - 1) - 1
    s = (k * W.std() if k else np.abs(W).max()) / lim
    return s * np.clip(np.round(W / s), -lim, lim)


def q_act(v, b, vmax):
    """Activaciones sin signo de b bits en [0, vmax]."""
    s = vmax / (2 ** b - 1)
    return s * np.clip(np.round(v / s), 0, 2 ** b - 1)


def exactitud(bw=None, ba=None, k=None):
    """Acierto en la prueba con pesos de bw bits y activaciones de ba bits (None = coma flotante)."""
    r = red()
    Xe, _, Xp, yp = datos()
    W1, W2 = r["W1"], r["W2"]
    if bw:
        W1, W2 = q_sim(W1, bw, k), q_sim(W2, bw, k)
    qx = qh = None
    if ba:
        hmax = np.maximum(Xe @ W1.T + r["b1"], 0).max()
        qx = lambda v: q_act(v, ba, 1.0)          # noqa: E731
        qh = lambda v: q_act(v, ba, hmax)         # noqa: E731
    return float(np.mean(adelante(Xp, W1, r["b1"], W2, r["b2"], qx, qh) == yp))


# ---------------------------------------------------------------- la capa oculta en enteros (51a)
def capa_entera(X):
    """h de 8 bits de la capa oculta, bit a bit como modelo.requant (vectorizado), y los acumuladores."""
    q = red()["q"]
    xq = np.round(X * 255).astype(np.int64)
    acc = xq @ np.array(q["w1"], dtype=np.int64).T + np.array(q["b1"], dtype=np.int64)
    t = (acc * q["m0"]) >> (q["desp"] - 1)
    return np.clip((t + 1) >> 1, 0, 255), acc


def exactitud_entera(pot2=False):
    """Capa oculta entera (51a) y capa de salida con pesos de 8 bits: argmax del acumulador.
    pot2: M redondeado a 2^-n (solución 46.10), y la escala de h cambia con él."""
    r, q = red(), red()["q"]
    _, _, Xp, yp = datos()
    h, acc = capa_entera(Xp)
    s_h = q["s_h"]
    if pot2:
        n = round(-math.log2(q["s_w"] * q["s_x"] / q["s_h"]))
        h = np.clip(((acc >> (n - 1)) + 1) >> 1, 0, 255)
        s_h = q["s_w"] * q["s_x"] * 2.0 ** n
    s_w2 = np.abs(r["W2"]).max() / 127
    w2 = np.round(r["W2"] / s_w2).astype(np.int64)
    b2 = np.round(r["b2"] / (s_w2 * s_h)).astype(np.int64)
    return float(np.mean(np.argmax(h @ w2.T + b2, 1) == yp))


# ---------------------------------------------------------------- error propagado por una capa
def sqnr_capa(bw=None, bx=None):
    """SQNR medida y teórica de y = W1·x (capa oculta, sin sesgo) en la prueba, en dB.
    Teoría: σ²_Δy = Σ_i (x_i² s_w²/12 + w_i² s_x²/12), promediada sobre neuronas e imágenes."""
    r = red()
    _, _, Xp, _ = datos()
    W = r["W1"]
    y = Xp @ W.T
    Wq, Xq = W, Xp
    teo = np.zeros_like(y)
    if bw:
        s_w = np.abs(W).max() / (2 ** (bw - 1) - 1)
        Wq = s_w * np.round(W / s_w)
        teo += (Xp ** 2).sum(1, keepdims=True) * s_w ** 2 / 12
    if bx:
        s_x = 1.0 / (2 ** bx - 1)
        Xq = s_x * np.round(Xp / s_x)
        teo += (W ** 2).sum(1)[None, :] * s_x ** 2 / 12
    e = Xq @ Wq.T - y
    pot = np.mean(y ** 2)
    return 10 * np.log10(pot / np.mean(e ** 2)), 10 * np.log10(pot / np.mean(teo))


def cresta():
    """Factor de cresta (máximo/eficaz) de los pesos W1 y de las entradas de la prueba."""
    W = red()["W1"]
    _, _, Xp, _ = datos()
    return float(np.abs(W).max() / np.sqrt(np.mean(W ** 2))), float(1.0 / np.sqrt(np.mean(Xp ** 2)))


def sqnr_cresta(b, kappa, con_signo=True):
    """SQNR de cuantificar una variable de factor de cresta κ con b bits (escala por el máximo)."""
    niveles = 2 ** (b - 1) - 1 if con_signo else 2 ** b - 1
    return 10 * np.log10(12 * niveles ** 2 / kappa ** 2)


# ---------------------------------------------------------------- recorte óptimo
def mse_recorte(c, b, dist="normal"):
    """Error cuadrático medio (varianza unidad) de cuantificar con s = c/(2^(b-1) − 1) y recortar en ±c:
    granular s²/12·P(|w| < c) + recorte 2∫_c^∞ (w − c)² p(w) dw."""
    s = c / (2 ** (b - 1) - 1)
    if dist == "normal":
        p, cola = stats.norm.pdf, stats.norm.sf
    else:
        lam = math.sqrt(2)
        p = lambda w: lam / 2 * np.exp(-lam * np.abs(w))    # noqa: E731
        cola = lambda w: 0.5 * np.exp(-lam * w)              # noqa: E731
    gran = s ** 2 / 12 * (1 - 2 * cola(c))
    rec = 2 * integrate.quad(lambda w: (w - c) ** 2 * p(w), c, np.inf)[0]
    return gran + rec


def mse_recorte_medido(c, b, w):
    s = c / (2 ** (b - 1) - 1)
    lim = 2 ** (b - 1) - 1
    return float(np.mean((s * np.clip(np.round(w / s), -lim, lim) - w) ** 2))


def recorte_optimo(b, dist="normal"):
    r = optimize.minimize_scalar(lambda c: mse_recorte(c, b, dist), bounds=(0.05, 12), method="bounded",
                                 options={"xatol": 1e-6})
    return float(r.x), float(r.fun)


# ---------------------------------------------------------------- sigmoide por tabla y por tramos
def sigmoide(x):
    return 1 / (1 + np.exp(-x))


def error_sigmoide(L, metodo="tabla", a=8.0, n=200001):
    """Error máximo en [−a, a) con L tramos: tabla (valor del centro) o tramos lineales (cuerdas)."""
    x = np.linspace(-a, a, n, endpoint=False)
    h = 2 * a / L
    k = np.floor((x + a) / h)
    x0 = -a + k * h
    if metodo == "tabla":
        aprox = sigmoide(x0 + h / 2)
    else:
        aprox = sigmoide(x0) + (sigmoide(x0 + h) - sigmoide(x0)) * (x - x0) / h
    return float(np.max(np.abs(aprox - sigmoide(x))))


def cota_sigmoide(L, metodo="tabla", a=8.0):
    h = 2 * a / L
    return h / 8 if metodo == "tabla" else h ** 2 / (48 * math.sqrt(3))


# ---------------------------------------------------------------- requantización
def error_m(BM, n=20000, semilla=46):
    """Error relativo máximo de M ≈ m0·2^-desp con m0 de BM bits, para M log-uniforme en [2^-30, 2^-2]."""
    rng = np.random.default_rng(semilla)
    Ms = 2.0 ** rng.uniform(-30, -2, n)
    e = 0.0
    for M in Ms:
        m0, desp = NEU.multiplicador(float(M), BM)
        e = max(e, abs(m0 * 2.0 ** -desp - M) / M)
    return e


def coincide_requant():
    """Fracción de salidas de la capa entera (m0 de 16 bits) iguales a round(acc·M) con M real."""
    q = red()["q"]
    _, _, Xp, _ = datos()
    h, acc = capa_entera(Xp)
    M = q["s_w"] * q["s_x"] / q["s_h"]
    ideal = np.clip(np.floor(acc * M + 0.5), 0, 255)
    return float(np.mean(h == ideal)), int(np.max(np.abs(h - ideal)))


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


def cifras():
    r = {}
    R, q = red(), red()["q"]
    Xe, ye, Xp, yp = datos()
    # la red
    r["n_entr"], r["n_prueba"] = coma(len(ye)), coma(len(yp))
    r["n_param"] = coma(R["W1"].size + R["b1"].size + R["W2"].size + R["b2"].size)
    n_mac = R["W1"].size + R["W2"].size
    r["n_mac"] = coma(n_mac)
    hmax = np.maximum(Xe @ R["W1"].T + R["b1"], 0).max(0)
    r["muertas"] = str(int((hmax == 0).sum()))
    r["w_cero"] = str(int((np.abs(np.array(q["w1"])).max(1) == 0).sum()))
    r["px_cero"] = str(int((Xe.max(0) == 0).sum()))
    r["acc_flot"] = pct(exactitud())
    r["acc_ent"] = pct(exactitud_entera())
    r["acc_pot2"] = pct(exactitud_entera(pot2=True))
    M = q["s_w"] * q["s_x"] / q["s_h"]
    n = round(-math.log2(M))
    r["pot2_n"] = str(n)
    r["pot2_err"] = pct(abs(2.0 ** -n - M) / M, 0)
    for b in (2, 3, 4):
        r[f"acc_w{b}_rec"] = pct(exactitud(bw=b, k=recorte_optimo(b, "laplace")[0]))
    for b in (8, 6, 4, 3, 2, 1):
        r[f"acc_w{b}"] = pct(exactitud(bw=b))
        r[f"acc_a{b}"] = pct(exactitud(ba=b))
        r[f"acc_wa{b}"] = pct(exactitud(bw=b, ba=b))
    # escalas reales de 51a
    r["s_w"] = coma(q["s_w"], 5)
    r["s_h"] = coma(q["s_h"], 4)
    r["m_real"] = cient(q["s_w"] * q["s_x"] / q["s_h"], 4)
    r["m0"], r["desp"] = coma(q["m0"]), str(q["desp"])
    r["m_aprox"] = cient(q["m0"] * 2.0 ** -q["desp"], 4)
    co, dmax = coincide_requant()
    r["requant_igual"], r["requant_dmax"] = pct(co, 2), str(dmax)
    # ejemplo de escala y punto cero: [−1,2; 3,0] en 8 bits sin signo
    s, z = NEU.escala_punto_cero(-1.2, 3.0, 8)
    r["ej_s"], r["ej_z"] = coma(s, 5), str(z)
    r["ej_cero"] = str(NEU.cuantifica(0.0, s, z, 8))
    r["ej_q1"] = str(NEU.cuantifica(1.0, s, z, 8))
    r["ej_v1"] = coma(s * (NEU.cuantifica(1.0, s, z, 8) - z), 4)
    # error propagado por la capa
    kw, kx = cresta()
    r["kappa_w"], r["kappa_x"] = coma(kw, 1), coma(kx, 2)
    for b in (8, 4, 2):
        mw, tw = sqnr_capa(bw=b)
        mx, tx = sqnr_capa(bx=b)
        mb, tb = sqnr_capa(bw=b, bx=b)
        r[f"sqnr_w{b}"], r[f"sqnr_w{b}_teo"] = db(mw), db(tw)
        r[f"sqnr_x{b}"], r[f"sqnr_x{b}_teo"] = db(mx), db(tx)
        r[f"sqnr_wx{b}"], r[f"sqnr_wx{b}_teo"] = db(mb), db(tb)
        r[f"cresta_w{b}"] = db(sqnr_cresta(b, kw))
    r["alineamiento"] = db(sqnr_capa(bw=8)[0] - sqnr_cresta(8, kw))
    # recorte
    for b in (2, 3, 4, 8):
        cn, mn = recorte_optimo(b)
        cl, ml = recorte_optimo(b, "laplace")
        r[f"copt_n{b}"], r[f"copt_l{b}"] = coma(cn, 2), coma(cl, 2)
        r[f"gan_n{b}"] = db(10 * math.log10(mse_recorte(4.0, b) / mn))
    W = R["W1"].ravel()
    sig = W.std()
    r["curtosis"] = coma(float(stats.kurtosis(W, fisher=False)), 1)
    r["max_sigma"] = coma(float(np.abs(W).max() / sig), 1)
    c4 = recorte_optimo(4, "laplace")[0] * sig
    m_max = mse_recorte_medido(np.abs(W).max(), 4, W)
    m_opt = min(mse_recorte_medido(c, 4, W) for c in np.linspace(0.5 * sig, np.abs(W).max(), 400))
    r["w4_ganancia"] = db(10 * math.log10(m_max / m_opt))
    r["w4_lap"] = db(10 * math.log10(m_max / mse_recorte_medido(c4, 4, W)))
    # binario
    r["bin_sqnr_n"] = db(-10 * math.log10(1 - 2 / math.pi), 2)
    r["bin_sqnr_l"] = db(10 * math.log10(2), 2)
    a = np.abs(W).mean()
    r["bin_alfa"] = coma(float(a), 4)
    r["bin_sqnr_w"] = db(10 * math.log10(np.mean(W ** 2) / np.mean((a * np.sign(W) - W) ** 2)), 2)
    # acumulador
    _, acc = capa_entera(Xp)
    yq = acc - np.array(q["b1"])
    r["acc_bits_peor"] = str(NEU.anchura_acumulador(8, 8, 6))
    r["acc_max"] = coma(int(np.abs(yq).max()))
    r["acc_bits_med"] = str(int(np.abs(yq).max()).bit_length() + 1)
    xq = np.round(Xp * 255)
    wq = np.array(q["w1"], dtype=float)
    sp = math.sqrt(np.mean(xq ** 2) * np.mean(wq ** 2))
    r["acc_bits_6s"] = str(math.ceil(math.log2(6 * sp * 8)) + 1)
    r["wa"] = str(NEU.anchura_acumulador())
    # sigmoide
    for L in (16, 64, 256):
        r[f"sig_t{L}"] = cient(error_sigmoide(L))
        r[f"sig_l{L}"] = cient(error_sigmoide(L, "lineal"))
        r[f"sig_t{L}_cota"] = cient(cota_sigmoide(L))
        r[f"sig_l{L}_cota"] = cient(cota_sigmoide(L, "lineal"))
    r["sig_cola"] = cient(float(sigmoide(-8.0)))
    r["sig_lsb"] = cient(1 / 512)
    # requantización
    r["em16"] = cient(error_m(16))
    r["em16_cota"] = cient(2.0 ** -16)
    r["em1"] = pct(error_m(1), 0)
    # coste de la red de dígitos con un MAC por ciclo
    try:
        ev = evidencia("51a-neurona")["sintesis"]
        f = ev["ecp5"]["fmax_mhz"]
        r["t_img_ecp5"] = coma(n_mac / f, 1) + " µs"
        r["img_s_ecp5"] = coma(int(f * 1e6 / n_mac))
        for fam in ("ice40", "ecp5", "kria"):
            if ev.get(fam, {}).get("fmax_mhz"):
                r[f"fmax_{fam}"] = coma(ev[fam]["fmax_mhz"], 0) + " MHz"
        for fam, s in ev.items():
            for rec, v in s.get("recursos", {}).items():
                r[f"{rec}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        k = ev.get("kria", {})
        if "wns_ns" in k:
            r["wns_kria"] = coma(k["wns_ns"], 2) + " ns"
            r["objetivo_kria"] = coma(k["objetivo_mhz"]) + " MHz"
    except (FileNotFoundError, KeyError):
        pass
    r["latencia"] = str(NEU.LATENCIA)
    # ejercicios
    r["ej5_8"] = str(NEU.anchura_acumulador(8, 8, math.ceil(math.log2(784))))
    r["ej5_4"] = str(NEU.anchura_acumulador(4, 4, math.ceil(math.log2(784))))
    r["ej5_nmax"] = "2" + str(48 - 1 - 8 - 8).translate(str.maketrans("0123456789", "⁰¹²³⁴⁵⁶⁷⁸⁹"))
    r["ej5_6s"] = str(math.ceil(math.log2(6 * 2000 * math.sqrt(784))) + 1)
    M = 0.004 * 0.02 / 0.05
    m0, d = NEU.multiplicador(M)
    r["ej6_m"] = coma(M, 4)
    r["ej6_m0"], r["ej6_desp"] = coma(m0), str(d)
    r["ej6_err"] = cient(abs(m0 * 2.0 ** -d - M) / M)
    r["ej6_y"] = str(NEU.requant(100000, m0, d))
    r["ej6_y_ideal"] = coma(100000 * M, 1)
    hl = math.sqrt(48 * math.sqrt(3) / 512)
    r["ej7_h_lin"] = coma(hl, 3)
    r["ej7_l_lin"] = coma(16 / hl, 1)
    r["ej7_l_tab"] = coma(int(16 / (8 / 512)))
    r["ej7_l_lin_ent"] = str(math.ceil(16 / hl))
    r["ej7_mem_lin"] = coma(2 * math.ceil(16 / hl) * 16) + " bits"
    r["ej7_mem_tab"] = coma(int(16 / (8 / 512)) * 16) + " bits"
    r["ej8_t32"] = coma(math.ceil(n_mac / 32) / f, 2) + " µs" if "t_img_ecp5" in r else "—"
    for b in (8, 4, 1):
        r[f"ej8_mem{b}"] = coma(n_mac * b // 8) + " bytes"
    for d, nom in (("51-e9-sigmoide-tramos", "e9"), ("51-e10-requant-potencia", "e10")):
        try:
            ev = evidencia(d)["sintesis"]
            for fam in ("ice40", "ecp5", "kria"):
                rr = ev.get(fam, {}).get("recursos", {})
                for rec in ("lut", "ff", "dsp"):
                    if rec in rr:
                        r[f"{nom}_{rec}_{fam}"] = coma(rr[rec]) if isinstance(rr[rec], int) else coma(rr[rec], 0)
            r[f"{nom}_fmax_ecp5"] = coma(ev["ecp5"]["fmax_mhz"], 0) + " MHz"
        except (FileNotFoundError, KeyError):
            pass
    t = (REPO / "evidencia" / "caminos" / "51a-neurona-ecp5.txt").read_text(encoding="utf-8")
    import re
    r["camino_mult"] = coma(float(re.search(r"logic\s+([\d.]+)\s+[\d.]+\s+Source \S+MULT18X18D\S*\.P", t).group(1)), 2) + " ns"
    tot = re.search(r"([\d.]+) ns logic, ([\d.]+) ns routing", t)
    r["camino_total"] = coma(float(tot.group(1)) + float(tot.group(2)), 2) + " ns"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
