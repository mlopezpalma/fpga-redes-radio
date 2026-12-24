"""Cifras del capítulo 47 (Sincronización): {=cap47.clave}.

Salen de los modelos bit a bit de hdl/47a-costas, hdl/47b-gardner y hdl/47c-agc (y de las soluciones 47-e9 y
47-e10), de la evidencia del banco (evidencia/*.json) o de NumPy. Las funciones de este módulo las usan también
figuras/47_graficas.py y figuras/47_figuras.py.

Uso: python calculos/cap47.py  → imprime un JSON {clave: "texto ya formateado, con coma decimal"}.
"""
import functools
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True   # importar los modelos no debe dejar __pycache__ en hdl/
REPO = Path(__file__).resolve().parents[1]


def _modelo(ruta):
    spec = importlib.util.spec_from_file_location("modelo_" + ruta.replace("/", "_").replace("-", "_"),
                                                  REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


COSTAS = _modelo("hdl/47a-costas")
GARDNER = _modelo("hdl/47b-gardner")
AGC = _modelo("hdl/47c-agc")
AGC_LOG = _modelo("soluciones/47-e9-agc-log")


# ---------------------------------------------------------------- formato
def coma(v, dec=2):
    if isinstance(v, (int, np.integer)):
        s = f"{abs(int(v)):,}".replace(",", " ") if abs(v) >= 10000 else str(abs(int(v)))
        return ("−" if v < 0 else "") + s
    s = f"{abs(v):,.{dec}f}".replace(",", " ").replace(".", ",")
    if abs(v) < 10000:
        s = s.replace(" ", "")
    return ("−" if v < 0 else "") + s


def cifra(v, sig=3):
    """Con «sig» cifras significativas y coma decimal."""
    if v == 0:
        return "0"
    dec = max(0, sig - 1 - int(math.floor(math.log10(abs(v)))))
    return coma(float(v), dec)


def db(v, dec=1):
    return coma(v, dec) + " dB"


# ---------------------------------------------------------------- PLL de 2.º orden
def h_ideal(a, b, n=4000):
    """Respuesta al impulso de H(z) = ((a+b)z⁻¹ − a z⁻²)/(1 − (2−a−b)z⁻¹ + (1−a)z⁻²)."""
    h = np.zeros(n)
    x = np.zeros(n)
    x[0] = 1
    for k in range(n):
        h[k] = ((a + b) * (x[k - 1] if k >= 1 else 0) - a * (x[k - 2] if k >= 2 else 0)
                + (2 - a - b) * (h[k - 1] if k >= 1 else 0) - (1 - a) * (h[k - 2] if k >= 2 else 0))
    return h


def h_47a(a, b, n=4000, entrada=None):
    """El lazo lineal con los registros de 47a: φ_y[k] = θ[k−1] − Θ[k−5], e[k] = φ_y[k−1],
    integ[k] = integ[k−1] + b·e[k−1], fcw[k] = a·e[k−1] + integ[k−1], Θ[k] = Θ[k−1] + fcw[k−1]
    (a y b ya incluyen K_d·K_0). Devuelve Θ ante la entrada θ (impulso por defecto)."""
    th = np.zeros(n) if entrada is None else np.asarray(entrada, float)
    if entrada is None:
        th[0] = 1
    T = np.zeros(n)
    py = np.zeros(n)
    e = np.zeros(n)
    integ = np.zeros(n)
    fcw = np.zeros(n)
    for k in range(1, n):
        py[k] = th[k - 1] - (T[k - 5] if k >= 5 else 0)
        e[k] = py[k - 1]
        integ[k] = integ[k - 1] + b * e[k - 1]
        fcw[k] = a * e[k - 1] + integ[k - 1]
        T[k] = T[k - 1] + fcw[k - 1]
    return T


def polos_47a(a, b):
    """Raíces del denominador del lazo con los retardos de 47a (para ζ efectivo)."""
    # Θ = fcw·z⁻¹/(1−z⁻¹); fcw = (a z⁻¹ + b z⁻²/(1−z⁻¹))·e; e = z⁻¹·φ_y; φ_y = −z⁻⁵·Θ (lazo)
    # 1 + G = 0 con G = z⁻⁸ (a(1−z⁻¹) + b z⁻¹)/(1−z⁻¹)²  → multiplica por z⁹
    p = np.zeros(10)
    p[0], p[1], p[2] = 1, -2, 1          # z⁹ − 2z⁸ + z⁷
    p[8] += a                            # a·z
    p[9] += -a + b                       # (b − a)
    return np.roots(p)


def zeta_de_polo(z):
    s = np.log(z)
    return -s.real / abs(s)


def parametros(a, b):
    """ζ, ω_nT y B_LT (fórmula del lazo analógico equivalente)."""
    wn = math.sqrt(b)
    z = a / (2 * wn)
    return z, wn, wn / 2 * (z + 1 / (4 * z))


def diseno(blt, zeta):
    """a y b para un B_LT y un ζ (aproximación ω_nT ≪ 1)."""
    wn = 2 * blt / (zeta + 1 / (4 * zeta))
    return 2 * zeta * wn, wn ** 2


AMP = 1024                                   # amplitud de prueba de 47a (LSB)
K0 = 2 * math.pi / 2 ** 32                   # rad por unidad de FCW


def ab_47a(gp=COSTAS.GP, gi=COSTAS.GI, kd=AMP):
    return kd * K0 * 2 ** gp, kd * K0 * 2 ** gi


# ---------------------------------------------------------------- medidas en el modelo de 47a
def s_costas(phis, qpsk, amp=AMP):
    """Curva S medida con el detector entero del modelo: el NCO aún en θ̂ = 0, media sobre los símbolos."""
    sims = ([1 + 1j, 1 - 1j, -1 + 1j, -1 - 1j] if qpsk else [1, -1])
    r = []
    for ph in phis:
        acc = 0
        for s in sims:
            x = amp * s / abs(s) * np.exp(1j * ph)
            c = COSTAS.Costas()
            for _ in range(3):
                e = c.paso(int(round(x.real)), int(round(x.imag)), 0, qpsk)[2]
            acc += e
        r.append(acc / len(sims))
    return np.array(r)


def fase_nco(c):
    return 2 * math.pi * c.fase / 2 ** 32


@functools.lru_cache(maxsize=None)
def jitter(gp, gi, esn0_db, n=24000, semilla=11):
    """Varianza del error de fase del NCO (rad²) en régimen, BPSK sin desvío, con E_s/N_0 dado."""
    sigma = AMP / math.sqrt(2 * 10 ** (esn0_db / 10))
    xi, xq, _ = COSTAS.senal(n, 0.0, 0.0, ruido=sigma, semilla=semilla)
    c = COSTAS.Costas(gp, gi)
    th = np.empty(n)
    for k in range(n):
        c.paso(xi[k], xq[k])
        th[k] = fase_nco(c)
    th = (th[3000:] + math.pi / 2) % math.pi - math.pi / 2     # ambigüedad de π de la BPSK
    return float(np.var(th))


def respuesta_escalon(gp=COSTAS.GP, gi=COSTAS.GI, paso=0.2, n=700):
    """Escalón de fase de «paso» rad en la entrada (símbolos +1, sin ruido): fase del NCO medida en el modelo."""
    c = COSTAS.Costas(gp, gi)
    th = np.empty(n)
    for k in range(n):
        x = AMP * np.exp(1j * (paso if k >= 50 else 0.0))
        c.paso(int(round(x.real)), int(round(x.imag)))
        th[k] = fase_nco(c)
    th = (th + math.pi) % (2 * math.pi) - math.pi
    return th


def adquisicion(df, n=1500, qpsk=0, gp=COSTAS.GP, gi=COSTAS.GI, fase0=0.7, semilla=4, ruido=20):
    xi, xq, _ = COSTAS.senal(n, df, fase0, ruido=ruido, qpsk=qpsk, semilla=semilla)
    c = COSTAS.Costas(gp, gi)
    fr, err, ph = np.empty(n), np.empty(n), np.empty(n)
    for k in range(n):
        _, _, e, f = c.paso(xi[k], xq[k], 0, qpsk)
        fr[k], err[k] = f / 2 ** 32, e
        ph[k] = fase_nco(c) - (2 * math.pi * df * k + fase0)
    M = 4 if qpsk else 2
    ph = (ph * M / 2 + math.pi) % (2 * math.pi) / (M / 2) - math.pi / (M / 2)   # error de fase módulo 2π/M
    return fr, err, ph


@functools.lru_cache(maxsize=None)
def ambiguedad(qpsk=1, n_fases=24, n=1500):
    """Fase inicial de la portadora frente a la fase en que engancha el NCO (medida en el modelo)."""
    f0 = np.linspace(0, 2 * math.pi, n_fases, endpoint=False)
    fin = []
    for k, f in enumerate(f0):
        xi, xq, _ = COSTAS.senal(n, 0.0, f, ruido=10, qpsk=qpsk, semilla=100 + k)
        c = COSTAS.Costas()
        for a, b in zip(xi, xq):
            c.paso(a, b, 0, qpsk)
        fin.append((fase_nco(c) - f + math.pi) % (2 * math.pi) - math.pi)
    return f0, np.array(fin)


@functools.lru_cache(maxsize=None)
def rango_enganche(qpsk=0, n=3000):
    """Para cada desvío (ciclos/muestra): saltos de ciclo (de π en BPSK) antes de enganchar, y si engancha."""
    dfs = np.round(np.arange(0.001, 0.0201, 0.001), 4)
    saltos, engancha = [], []
    M = 4 if qpsk else 2
    for df in dfs:
        fr, _, ph = adquisicion(float(df), n=n, qpsk=qpsk, ruido=0)
        u = np.unwrap(ph * M) / M
        saltos.append(int(round(abs(u[-1] - u[0]) / (2 * math.pi / M))))
        engancha.append(abs(np.mean(fr[-300:]) - df) < 1e-4)
    return dfs, np.array(saltos), np.array(engancha)


# ---------------------------------------------------------------- Gardner
def g_rc(t, alfa):
    return GARDNER.coseno_alzado(t, alfa)


def s_gardner(tau, alfa, m=12):
    """Curva S de Gardner: Σ_m g(m + τ − ½)·[g(m + τ) − g(m − 1 + τ)] (T = 1, símbolos ±1)."""
    tau = np.asarray(tau, float)
    r = np.zeros_like(tau)
    for k in range(-m, m + 1):
        r += g_rc(k + tau - 0.5, alfa) * (g_rc(k + tau, alfa) - g_rc(k - 1 + tau, alfa))
    return r


@functools.lru_cache(maxsize=None)
def s_gardner_medida(alfa, puntos=13, n=3000):
    """Curva S medida en el modelo de 47b con el lazo abierto (w = ½, μ = 0): media de e / A²."""
    taus = np.linspace(-0.5, 0.5, puntos)
    r = []
    for t in taus:
        x, _, _ = GARDNER.senal(n, ppm=0, tau=t + 0.5, alfa=alfa, amp=800)
        g = GARDNER.Gardner(abierto=True)
        es = []
        for v in x:
            g.paso(v)
            if g.ev:
                es.append(g.e)
        r.append(np.mean(es[50:]) / 800 ** 2)
    return taus, np.array(r)


def farrow(xs, mu, lineal=False):
    """Interpolante entre xs[1] y xs[2] (xs = x[m−1], x[m], x[m+1], x[m+2]) en coma flotante."""
    xm1, x0, x1, x2 = xs
    if lineal:
        return x0 + mu * (x1 - x0)
    v2 = 0.5 * (x2 - x1 - x0 + xm1)
    v1 = 0.5 * (-x2 + 3 * x1 - x0 - xm1)
    return (v2 * mu + v1) * mu + x0


@functools.lru_cache(maxsize=None)
def error_interpolacion(alfa=0.5, puntos=21, simbolos=600, lineal=False):
    """Error cuadrático medio del interpolante (relativo a la amplitud) frente a μ, con 2 muestras/símbolo."""
    rng = np.random.default_rng(1)
    a = rng.choice([-1, 1], simbolos)
    def sig(t):
        t = np.asarray(t, float)
        return sum(a[j] * g_rc(t - j, alfa) for j in range(simbolos))
    n0 = simbolos // 2
    xs = sig((n0 * 2 + np.arange(-2, 204)) / 2)
    k = np.arange(4, 200)
    mus = np.linspace(0, 1, puntos)
    rms = []
    for mu in mus:
        e = farrow((xs[k - 1], xs[k], xs[k + 1], xs[k + 2]), mu, lineal) - sig((n0 * 2 + k - 2 + mu) / 2)
        rms.append(math.sqrt(np.mean(np.square(e))))
    return mus, np.array(rms)


def gardner_lazo(ppm=300, n=8000, tau=0.3, ruido=0.0, semilla=1, **kw):
    x, _, _ = GARDNER.senal(n, ppm=ppm, tau=tau, ruido=ruido, semilla=semilla)
    g = GARDNER.Gardner(**kw)
    ys, ws, es = [], np.empty(n), []
    for k, v in enumerate(x):
        s, sv, e, w = g.paso(v)
        ws[k] = w
        if sv:
            ys.append(s)
            es.append(e)
    return np.array(ys), ws, np.array(es)


# ---------------------------------------------------------------- AGC
def agc_respuesta(niveles, n=9000, log=False, f=0.0937):
    x = AGC.senal(n, niveles, f=f)
    a = AGC_LOG.AgcLog() if log else AGC.Agc()
    r = np.array([a.paso(v) for v in x])
    return np.array(x), r[:, 0], r[:, 1]


def constante_medida(nivel, log=False, n=6000):
    """Muestras hasta recorrer el 63 % del camino de la ganancia tras un salto pequeño, de 1,25·nivel a nivel."""
    x, y, g = agc_respuesta([round(1.25 * nivel), nivel], n=n, log=log)
    mitad = n // 2
    g0, g1 = g[mitad - 200:mitad].mean(), g[-300:].mean()
    obj = g0 + (1 - math.exp(-1)) * (g1 - g0)
    k = np.argmax((g[mitad:] - obj) * np.sign(g1 - g0) >= 0)
    return int(k)


def agc_mu_critico(D=2):
    """μa máximo estable con D ciclos más de retardo en el lazo: z^D (z − 1) + μa = 0 en el círculo unidad."""
    lo, hi = 0.0, 2.0
    for _ in range(60):
        m = (lo + hi) / 2
        p = np.zeros(D + 2)
        p[0], p[1] = 1, -1
        p[-1] += m
        if np.max(np.abs(np.roots(p))) < 1:
            lo = m
        else:
            hi = m
    return lo


# ---------------------------------------------------------------- evidencia
def evidencia(nombre):
    return json.loads((REPO / "evidencia" / f"{nombre}.json").read_text(encoding="utf-8"))


# ---------------------------------------------------------------- cifras
def cifras():
    r = {}
    # para qué sirve: desvíos típicos
    r["desvio_433"] = coma(2 * 20e-6 * 433.92e6 / 1e3, 1) + " kHz"
    r["desvio_433_rel"] = cifra(2 * 20e-6 * 433.92e6 / 1e6, 2)
    r["slip_100ppm"] = coma(int(round(1 / 100e-6)))

    # 47a: ganancias y parámetros
    a, b = ab_47a()
    z, wn, blt = parametros(a, b)
    r["gp"], r["gi"] = str(COSTAS.GP), str(COSTAS.GI)
    r["amp"] = coma(AMP)
    r["k0"] = coma(K0 * 1e9, 2) + "·10⁻⁹ rad"
    r["a_47a"], r["b_47a"] = cifra(a, 3), cifra(b, 3)
    r["zeta_47a"], r["wn_47a"], r["blt_47a"] = cifra(z, 2), cifra(wn, 3), cifra(blt, 3)
    r["retardo"] = str(COSTAS.RETARDO)
    h1 = h_ideal(a, b)
    r["blt_ideal"] = cifra(0.5 * np.sum(h1 ** 2), 3)
    h2 = h_47a(a, b)
    r["blt_retardo"] = cifra(0.5 * np.sum(h2 ** 2), 3)
    polos = polos_47a(a, b)
    dom = polos[np.argmax(np.abs(polos))]
    r["zeta_retardo"] = cifra(zeta_de_polo(dom), 2)
    # diseño a partir de B_LT y ζ
    ad, bd = diseno(0.01, 1 / math.sqrt(2))
    r["a_dis"], r["b_dis"] = cifra(ad, 3), cifra(bd, 3)
    r["gp_dis"] = coma(math.log2(ad / (AMP * K0)), 2)
    r["gi_dis"] = coma(math.log2(bd / (AMP * K0)), 2)
    # escalón de fase: sobreoscilación medida y con el modelo lineal con retardos
    th = respuesta_escalon()
    r["sobre_medida"] = coma(100 * (th[50:].max() / 0.2 - 1), 0) + " %"
    ent = np.zeros(700)
    ent[50:] = 0.2
    lin = h_47a(a, b, n=700, entrada=ent)
    r["sobre_lineal"] = coma(100 * (lin.max() / 0.2 - 1), 0) + " %"
    # jitter: B_LT medido
    for esn0 in (10, 20):
        v = jitter(COSTAS.GP, COSTAS.GI, esn0)
        teo = 0.5 * np.sum(h2 ** 2) / 10 ** (esn0 / 10)
        r[f"jit_{esn0}"] = cifra(v, 2) + " rad²"
        r[f"jit_teo_{esn0}"] = cifra(teo, 2) + " rad²"
        r[f"jit_grados_{esn0}"] = coma(math.degrees(math.sqrt(v)), 2) + "°"
        r[f"blt_med_{esn0}"] = cifra(v * 10 ** (esn0 / 10), 3)
    # adquisición en el banco y en el modelo
    fr, _, ph = adquisicion(0.002, n=3000, ruido=30, semilla=42)
    r["frec_med"] = cifra(np.mean(fr[-500:]), 4)
    k = int(np.argmax(np.convolve(np.abs(ph) < 0.1, np.ones(100), "valid") == 100))
    r["t_enganche"] = coma(k)
    dfs, saltos, ok = rango_enganche()
    r["df_sin_saltos"] = cifra(dfs[(saltos == 0) & ok].max(), 2)
    r["df_max"] = cifra(dfs[ok].max(), 2)
    r["saltos_max"] = str(int(saltos[ok].max()))
    r["df_lim"] = cifra(a / (2 * math.pi), 2)
    # curvas S de Costas
    r["kd_qpsk"] = coma(math.sqrt(2) * AMP, 0)
    # ambigüedad
    f0, fin = ambiguedad()
    r["n_saltos"] = str(len(set(np.round(fin / (math.pi / 2)).astype(int) % 4)))

    # 47b: Gardner
    tt = np.linspace(-1e-3, 1e-3, 3)
    pend = (s_gardner(tt[2:], 0.5) - s_gardner(tt[:1], 0.5))[0] / 2e-3
    r["kd_gardner"] = cifra(pend, 3)
    for al in (0.25, 0.5, 1.0):
        nom = str(al).replace(".", "")
        r[f"smax_{nom}"] = cifra(float(np.max(s_gardner(np.linspace(0, 0.5, 201), al))), 2)
    kd = pend * 800 ** 2                          # e por símbolo de error, con A = 800
    k0g = 2 / 2 ** GARDNER.F                      # símbolos por unidad de w y por símbolo
    ag, bg = kd * k0g * 2 ** -GARDNER.GP, kd * k0g * 2 ** -GARDNER.GI
    zg, wg, bg_lt = parametros(ag, bg)
    r["a_47b"], r["b_47b"], r["zeta_47b"], r["blt_47b"] = cifra(ag, 3), cifra(bg, 3), cifra(zg, 2), cifra(bg_lt, 3)
    r["gp_b"], r["gi_b"] = str(GARDNER.GP), str(GARDNER.GI)
    ys, ws, _ = gardner_lazo(ppm=300, n=16000)
    r["w_esp_300"] = coma(2 ** 15 / (1 + 300e-6), 1)
    r["w_med_300"] = coma(float(ws[-4000:].mean()), 1)
    ult = np.abs(ys[-2000:])
    r["ojo_min"] = coma(int(ult.min()))
    r["mer"] = db(20 * math.log10(800 / math.sqrt(np.mean((ult - 800) ** 2))))
    mus, e_par = error_interpolacion()
    _, e_lin = error_interpolacion(lineal=True)
    r["int_par"] = db(20 * math.log10(e_par[len(mus) // 2]))
    r["int_lin"] = db(20 * math.log10(e_lin[len(mus) // 2]))
    yl, wl, _ = gardner_lazo(ppm=300, n=16000, lineal=True)
    ul = np.abs(yl[-2000:])
    r["mer_lin"] = db(20 * math.log10(800 / math.sqrt(np.mean((ul - 800) ** 2))))

    # 47c: AGC
    mu = 2.0 ** -(AGC.GF + AGC.S)
    r["mu_agc"] = "2⁻¹⁴"
    r["mu_agc_num"] = cifra(mu, 3)
    for nivel in (100, 1000):
        am = 2 / math.pi * nivel
        r[f"tau_teo_{nivel}"] = coma(1 / (mu * am), 0)
        r[f"tau_med_{nivel}"] = coma(constante_medida(nivel))
        r[f"tau_log_{nivel}"] = coma(constante_medida(nivel, log=True))
    r["tau_log_teo"] = coma(1 / (AGC_LOG.MU_NUM * AGC.REF), 0)
    r["mua_crit"] = cifra(agc_mu_critico(2), 3)
    r["a_crit"] = coma(agc_mu_critico(2) / mu, 0)
    r["ref"] = coma(AGC.REF)
    r["pico_ref"] = coma(math.pi / 2 * AGC.REF, 0)

    # cifras de la teoría que se leen en las gráficas
    r["det_err_05"] = coma(100 * (0.5 - math.sin(0.5)) / math.sin(0.5), 1) + " %"
    aa, bb = 2 * 0.707 * 0.05, 0.05 ** 2
    r["sobre_0707"] = coma(100 * (np.cumsum(h_ideal(aa, bb, 400)).max() - 1), 0) + " %"
    r["ruido_0707"] = coma(100 * (0.707 + 1 / (4 * 0.707) - 1), 0) + " %"
    v = 0.5 * np.sum(h2 ** 2) / 10
    r["ej6_var"] = cifra(v, 2) + " rad²"
    r["ej6_grados"] = coma(math.degrees(math.sqrt(v)), 2) + "°"
    r["ej6_blt"] = cifra(0.5 * np.sum(h2 ** 2) / 4, 3)
    r["ej5_zeta"] = r["zeta_47a"]
    a2, b2 = ab_47a(kd=AMP / 2)
    r["ej5_blt_mitad"] = cifra(parametros(a2, b2)[2], 3)
    r["ej5_zeta_mitad"] = cifra(parametros(a2, b2)[0], 2)
    r["ej2_min"] = "1"
    r["ej7_rel"] = cifra(2 * 20e-6 * 433.92e6 / 1e6, 2)
    r["ej1_polo"] = cifra(1 - a, 4)
    r["ej1_tau"] = coma(1 / a, 0)

    # soluciones con HDL
    e9 = evidencia("47-e9-agc-log")["sintesis"]
    e10 = evidencia("47-e10-gardner-lineal")["sintesis"]
    r["dsp_e9_ecp5"] = coma(e9["ecp5"]["recursos"]["dsp"])
    r["lut_e9_ecp5"] = coma(e9["ecp5"]["recursos"]["lut"])
    r["dsp_e10_ecp5"] = coma(e10["ecp5"]["recursos"]["dsp"])
    r["lut_e10_ecp5"] = coma(e10["ecp5"]["recursos"]["lut"])

    # síntesis
    for d, nom in (("47a-costas", "a"), ("47b-gardner", "b"), ("47c-agc", "c")):
        ev = evidencia(d)["sintesis"]
        for fam, s in ev.items():
            if s.get("fmax_mhz") and fam != "gowin":
                r[f"fmax_{nom}_{fam}"] = coma(s["fmax_mhz"], 0) + " MHz"
            if "recursos" in s:
                for rec, v in s["recursos"].items():
                    r[f"{rec}_{nom}_{fam}"] = coma(v) if isinstance(v, int) else coma(v, 1)
        k26 = ev.get("kria", {})
        if "wns_ns" in k26:
            r[f"wns_{nom}_kria"] = coma(k26["wns_ns"], 2) + " ns"
            r[f"objetivo_{nom}_kria"] = coma(k26["objetivo_mhz"]) + " MHz"
    # en la placa: resolución con 27 MHz y símbolos por segundo
    r["fs_tang"] = "27 MHz"
    r["df_tang_hz"] = coma(0.002 * 27e6 / 1e3, 0) + " kHz"
    return r


if __name__ == "__main__":
    json.dump(cifras(), sys.stdout, ensure_ascii=False)
