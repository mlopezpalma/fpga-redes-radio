"""Simulaciones del capítulo 48 (OFDM y espectro ensanchado) → evidencia/48-sim.json.

  - PAPR: CCDF de la potencia de pico de 20 000 símbolos del modelo bit a bit de hdl/48a-ofdm;
  - LoRa: tasa de error de símbolo (SER) frente a la SNR para SF = 7…12, con el dechirp y la FFT en coma
    flotante (el modelo entero de hdl/48b-lora se usa para SF = 7: su SER coincide con la de coma flotante);
  - la red que reconoce la modulación: datos sintéticos de siete clases (BPSK, QPSK, 16-QAM y 2-FSK del
    capítulo 46; OFDM, DSSS y LoRa de este), rasgos, una red densa entrenada con NumPy (Adam, entropía
    cruzada) y su matriz de confusión frente a la SNR. Semilla fija: 43.
Tarda unos minutos; calculos/cap48.py y las figuras leen el resultado.
Uso: python calculos/cap48_sim.py [papr|lora|red ...]
"""
import importlib.util
import json
import sys
import time
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
SALIDA = REPO / "evidencia" / "48-sim.json"


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


OFDM = _modelo("hdl/48a-ofdm", "modelo_48a")
LORA = _modelo("hdl/48b-lora", "modelo_48b")
QPSK = _modelo("hdl/46a-mod-qpsk", "modelo_46a")


# ---------------------------------------------------------------- PAPR
def papr(n_sim=20000, semilla=43):
    rng = np.random.default_rng(semilla)
    datos = rng.integers(0, 4, n_sim * len(OFDM.DATOS)).tolist()
    re, im = OFDM.ofdm(datos)
    x = (re + 1j * im).reshape(n_sim, -1)[:, OFDM.CP:].astype(complex)
    p = np.abs(x) ** 2
    papr_db = 10 * np.log10(p.max(axis=1) / p.mean(axis=1))
    rejilla = np.arange(0, 12.01, 0.25)
    ccdf = [float(np.mean(papr_db > g)) for g in rejilla]
    return {"rejilla": rejilla.tolist(), "ccdf": ccdf, "max": float(papr_db.max()),
            "mediana": float(np.median(papr_db)), "pico_abs": int(np.max(np.abs(np.concatenate([re, im])))),
            "rms": float(np.sqrt(np.mean(re.astype(float) ** 2 + im.astype(float) ** 2))), "n": n_sim}


# ---------------------------------------------------------------- LoRa
def chirps_float(simbolos, sf):
    M = 1 << sf
    n = np.arange(M)
    s = np.asarray(simbolos)[:, None]
    k = (s + n) % M
    inc = (k - M / 2) / M                      # frecuencia en vueltas por muestra
    fase = np.concatenate([np.zeros((len(s), 1)), np.cumsum(inc, axis=1)[:, :-1]], axis=1)
    return np.exp(2j * np.pi * fase)


def ser_lora(semilla=43):
    rng = np.random.default_rng(semilla)
    out = {}
    for sf in range(7, 13):
        M = 1 << sf
        snrs = np.arange(-26.0, -2.0, 1.0)
        base = np.conj(chirps_float([0], sf))[0]
        n_sim = max(400, 3000 >> (sf - 7))
        ser = []
        for snr in snrs:
            err = tot = 0
            for _ in range(4):
                s = rng.integers(0, M, n_sim // 4)
                x = chirps_float(s, sf)
                sigma = np.sqrt(1 / (2 * 10 ** (snr / 10)))
                x = x + sigma * (rng.standard_normal(x.shape) + 1j * rng.standard_normal(x.shape))
                k = np.argmax(np.abs(np.fft.fft(x * base, axis=1)), axis=1)
                err += int(np.sum(k != s))
                tot += len(s)
            ser.append(err / tot)
        out[str(sf)] = {"snr": snrs.tolist(), "ser": ser, "n": n_sim}
    # SF = 7 con el modelo entero del hardware (dechirp redondeado, FFT escalada de 28a): con amplitud 3000
    # el ruido casi no se recorta en ±23 000; con 12 000 (la del banco) se recorta y se pierde algo de SNR
    snrs = np.arange(-16.0, -6.0, 1.0)
    for clave, amp in (("hw7", 3000), ("hw7_recorte", 12000)):
        ser_hw = []
        for i, snr in enumerate(snrs):
            r = np.random.default_rng(1000 + i)
            s = r.integers(0, 128, 400).tolist()
            xr, xi = LORA.con_ruido(s, snr, 2000 + i, amplitud=amp)
            d, _ = LORA.demodula(xr, xi)
            ser_hw.append(float(np.mean(np.array(d) != np.array(s))))
        out[clave] = {"snr": snrs.tolist(), "ser": ser_hw, "n": 400, "amplitud": amp}
    return out


# ---------------------------------------------------------------- red de reconocimiento
CLASES = ["BPSK", "QPSK", "16-QAM", "2-FSK", "OFDM", "DSSS", "LoRa"]
NS = 1024                    # muestras por ejemplo
BARKER = np.array([1, -1, 1, 1, -1, 1, 1, 1, -1, -1, -1])
H_RRC = QPSK.rrc_tomas()     # RRC de 46a: 25 tomas, 4 muestras por símbolo, beta = 0,35


def _rrc(sim, rng):
    up = np.zeros(len(sim) * QPSK.L, dtype=complex)
    up[::QPSK.L] = sim
    return np.convolve(up, H_RRC)[len(H_RRC):len(H_RRC) + NS]


def senal(clase, rng):
    """Un ejemplo de NS muestras complejas, potencia 1, sin ruido."""
    ns = NS // QPSK.L + 16
    if clase == "BPSK":
        x = _rrc(rng.choice([-1.0, 1.0], ns), rng)
    elif clase == "QPSK":
        x = _rrc((rng.choice([-1.0, 1.0], ns) + 1j * rng.choice([-1.0, 1.0], ns)), rng)
    elif clase == "16-QAM":
        n = [-3.0, -1.0, 1.0, 3.0]
        x = _rrc(rng.choice(n, ns) + 1j * rng.choice(n, ns), rng)
    elif clase == "2-FSK":                       # fase continua, 4 muestras por bit, h = 1
        b = np.repeat(rng.choice([-1.0, 1.0], ns), QPSK.L)[:NS]
        x = np.exp(2j * np.pi * np.cumsum(b / (2 * QPSK.L)))
    elif clase == "OFDM":
        n_sim = NS // (OFDM.N + OFDM.CP) + 2
        re, im = OFDM.ofdm(rng.integers(0, 4, n_sim * len(OFDM.DATOS)).tolist())
        x = (re + 1j * im).astype(complex)
        o = rng.integers(0, OFDM.N + OFDM.CP)
        x = x[o:o + NS]
    elif clase == "DSSS":                        # BPSK por Barker 11, 4 muestras por chip
        d = rng.choice([-1.0, 1.0], ns // 11 + 2)
        chips = (d[:, None] * BARKER[None, :]).reshape(-1)
        o = rng.integers(0, 11)
        x = _rrc(chips[o:o + ns], rng)
    else:                                        # LoRa, SF = 7, una muestra por chip
        x = chirps_float(rng.integers(0, 128, NS // 128 + 1), 7).reshape(-1)
        o = rng.integers(0, 128)
        x = x[o:o + NS]
    x = x * np.exp(2j * np.pi * rng.random())    # fase de portadora al azar
    return x / np.sqrt(np.mean(np.abs(x) ** 2))


def rasgos(x):
    """Rasgos del bloque: cumulantes, envolvente, frecuencia instantánea, autocorrelación y espectro."""
    c21 = np.mean(np.abs(x) ** 2)
    c20 = np.mean(x ** 2)
    c40 = np.mean(x ** 4) - 3 * c20 ** 2
    c42 = np.mean(np.abs(x) ** 4) - np.abs(c20) ** 2 - 2 * c21 ** 2
    a = np.abs(x)
    f = np.angle(x[1:] * np.conj(x[:-1]))
    r = [np.abs(np.mean(x[m:] * np.conj(x[:-m]))) / c21 for m in (1, 2, 4, 8, 44, 64)]
    P = np.abs(np.fft.fft(x.reshape(8, -1), axis=1)) ** 2
    P = P.mean(axis=0).reshape(16, -1).sum(axis=1)
    P = np.log10(P / P.sum() + 1e-6)
    return np.concatenate([[np.abs(c20) / c21, np.abs(c40) / c21 ** 2, c42 / c21 ** 2,
                            np.std(a) / np.mean(a), np.std(f), np.mean(np.abs(np.diff(f)))], r, P])


def datos(n_por_clase, snrs, rng):
    X, y, s = [], [], []
    for c, nombre in enumerate(CLASES):
        for i in range(n_por_clase):
            snr = snrs[i % len(snrs)] if len(snrs) < n_por_clase else rng.choice(snrs)
            x = senal(nombre, rng)
            sigma = np.sqrt(1 / (2 * 10 ** (snr / 10)))
            x = x + sigma * (rng.standard_normal(NS) + 1j * rng.standard_normal(NS))
            X.append(rasgos(x))
            y.append(c)
            s.append(snr)
    return np.array(X), np.array(y), np.array(s)


def entrena(X, y, capas=(32, 16), epocas=60, lote=128, paso=3e-3, semilla=43):
    rng = np.random.default_rng(semilla)
    dims = [X.shape[1], *capas, len(CLASES)]
    W = [rng.standard_normal((a, b)) * np.sqrt(2 / a) for a, b in zip(dims[:-1], dims[1:])]
    b = [np.zeros(d) for d in dims[1:]]
    m = [np.zeros_like(p) for p in W + b]
    v = [np.zeros_like(p) for p in W + b]
    t = 0
    historia = []
    for ep in range(epocas):
        orden = rng.permutation(len(X))
        perdida = 0.0
        for i in range(0, len(X), lote):
            idx = orden[i:i + lote]
            h = [X[idx]]
            for k in range(len(W)):
                z = h[-1] @ W[k] + b[k]
                h.append(np.maximum(z, 0) if k < len(W) - 1 else z)
            z = h[-1] - h[-1].max(axis=1, keepdims=True)
            p = np.exp(z) / np.exp(z).sum(axis=1, keepdims=True)
            perdida += -np.sum(np.log(p[np.arange(len(idx)), y[idx]] + 1e-12))
            g = p.copy()
            g[np.arange(len(idx)), y[idx]] -= 1
            g /= len(idx)
            gW, gb = [None] * len(W), [None] * len(W)
            for k in reversed(range(len(W))):
                gW[k] = h[k].T @ g
                gb[k] = g.sum(axis=0)
                if k:
                    g = (g @ W[k].T) * (h[k] > 0)
            t += 1
            for j, (prm, gr) in enumerate(zip(W + b, gW + gb)):
                m[j] = 0.9 * m[j] + 0.1 * gr
                v[j] = 0.999 * v[j] + 0.001 * gr ** 2
                prm -= paso * (m[j] / (1 - 0.9 ** t)) / (np.sqrt(v[j] / (1 - 0.999 ** t)) + 1e-8)
        historia.append(perdida / len(X))
    return W, b, historia


def predice(W, b, X):
    h = X
    for k in range(len(W)):
        h = h @ W[k] + b[k]
        if k < len(W) - 1:
            h = np.maximum(h, 0)
    return np.argmax(h, axis=1)


def red(semilla=43):
    rng = np.random.default_rng(semilla)
    t0 = time.time()
    snr_ent = np.arange(-10, 21, 1.0)
    Xe, ye, _ = datos(3000, snr_ent, rng)
    mu, sd = Xe.mean(axis=0), Xe.std(axis=0) + 1e-9
    W, b, hist = entrena((Xe - mu) / sd, ye, semilla=semilla)
    snr_prueba = [-10, -5, 0, 5, 10, 15, 20]
    res = {}
    for snr in snr_prueba:
        Xp, yp, _ = datos(400, [float(snr)], rng)
        yh = predice(W, b, (Xp - mu) / sd)
        cm = np.zeros((len(CLASES), len(CLASES)), dtype=int)
        for a, c in zip(yp, yh):
            cm[a, c] += 1
        res[str(snr)] = {"confusion": cm.tolist(), "acierto": float(np.mean(yp == yh))}
    params = sum(w.size for w in W) + sum(x.size for x in b)
    return {"clases": CLASES, "rasgos": int(Xe.shape[1]), "capas": [int(Xe.shape[1]), 32, 16, len(CLASES)],
            "parametros": int(params), "n_entrena": int(len(Xe)), "n_prueba_por_snr": 400 * len(CLASES),
            "perdida": hist, "por_snr": res, "segundos": round(time.time() - t0, 1)}


if __name__ == "__main__":
    que = sys.argv[1:] or ["papr", "lora", "red"]
    previo = json.loads(SALIDA.read_text(encoding="utf-8")) if SALIDA.exists() else {}
    for q in que:
        previo[q] = {"papr": papr, "lora": ser_lora, "red": red}[q]()
        print(q, "hecho", file=sys.stderr)
    SALIDA.write_text(json.dumps(previo, ensure_ascii=False) + "\n", encoding="utf-8")
