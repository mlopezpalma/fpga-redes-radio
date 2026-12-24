"""Entrena la red de 31c-clasificador con sonidos sintéticos, la cuantifica y escribe los pesos del RTL.

Cuatro clases de tramas de 512 muestras a 48 kHz (10,7 ms), generadas aquí con una semilla fija:
  silencio  ruido blanco gaussiano de -80 a -60 dBFS (eficaz)
  tono      seno de 100 Hz a 4 kHz, con 2.º y 3.er armónicos de hasta 0,3, de -40 a -3 dBFS de pico
  ruido     ruido gaussiano pasado por un polo real (0 a 0,9), de -40 a -6 dBFS (eficaz)
  golpe     ráfaga de ruido con caída exponencial (0,5 a 4 ms) sobre silencio, de -30 a -3 dBFS de pico
Red 4-8-4 con ReLU en coma flotante (NumPy, Adam, entropía cruzada), entrada f/64. Después, pesos de 8 bits
con escalas potencia de dos: la requantificación de la capa oculta es un desplazamiento S1.
Escribe rtl/pesos1.hex, sesgos1.hex, pesos2.hex, sesgos2.hex, red.vh y red.json (exactitudes y escalas).
Uso: python entrena.py
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import modelo  # noqa: E402

FS, N = 48000, modelo.N
AQUI = Path(__file__).resolve().parent
SEMILLA = 26


def db(v):
    return 10 ** (v / 20) * 32767


def trama(clase, rng):
    n = np.arange(N)
    if clase == 0:
        x = rng.normal(0, db(rng.uniform(-80, -60)), N)
    elif clase == 1:
        f = math.exp(rng.uniform(math.log(100), math.log(4000)))
        fi = rng.uniform(0, 2 * math.pi, 3)
        a2, a3 = rng.uniform(0, 0.3, 2)
        s = np.sin(2 * np.pi * f * n / FS + fi[0]) + a2 * np.sin(4 * np.pi * f * n / FS + fi[1]) \
            + a3 * np.sin(6 * np.pi * f * n / FS + fi[2])
        x = s / np.abs(s).max() * db(rng.uniform(-40, -3)) + rng.normal(0, db(-75), N)
    elif clase == 2:
        a = rng.uniform(0, 0.9)
        e = rng.normal(0, 1, N + 200)
        y = np.zeros_like(e)
        for k in range(1, len(e)):
            y[k] = (1 - a) * e[k] + a * y[k - 1]
        y = y[200:]
        x = y / y.std() * db(rng.uniform(-40, -6))
    else:
        t0 = rng.integers(0, N // 2)
        tau = rng.uniform(0.5e-3, 4e-3) * FS
        env = np.where(n >= t0, np.exp(-(n - t0) / tau), 0.0)
        r = rng.normal(0, 1, N) * env
        x = r / np.abs(r).max() * db(rng.uniform(-30, -3)) + rng.normal(0, db(rng.uniform(-80, -60)), N)
    return [int(v) for v in np.clip(np.round(x), -32768, 32767)]


def conjunto(por_clase, semilla):
    rng = np.random.default_rng(semilla)
    X, y, tramas = [], [], []
    for k in range(por_clase):
        for c in range(4):
            t = trama(c, rng)
            tramas.append(t)
            X.append(modelo.rasgos_trama(t))
            y.append(c)
    return np.array(X, dtype=np.int64), np.array(y), tramas


def entrenar(X, y, semilla=SEMILLA, pasos=3000):
    rng = np.random.default_rng(semilla)
    u = X / 64.0
    W1 = rng.normal(0, 0.5, (8, 4)); b1 = np.zeros(8)
    W2 = rng.normal(0, 0.5, (4, 8)); b2 = np.zeros(4)
    par = [W1, b1, W2, b2]
    m = [np.zeros_like(p) for p in par]; v = [np.zeros_like(p) for p in par]
    Y = np.eye(4)[y]
    for t in range(1, pasos + 1):
        z1 = u @ W1.T + b1; h = np.maximum(z1, 0)
        z2 = h @ W2.T + b2
        z2 -= z2.max(1, keepdims=True)
        pr = np.exp(z2); pr /= pr.sum(1, keepdims=True)
        g2 = (pr - Y) / len(y)
        gW2 = g2.T @ h; gb2 = g2.sum(0)
        gh = g2 @ W2 * (z1 > 0)
        gW1 = gh.T @ u; gb1 = gh.sum(0)
        for k, g in enumerate([gW1, gb1, gW2, gb2]):
            m[k] = 0.9 * m[k] + 0.1 * g
            v[k] = 0.999 * v[k] + 0.001 * g * g
            par[k] -= 0.01 * (m[k] / (1 - 0.9 ** t)) / (np.sqrt(v[k] / (1 - 0.999 ** t)) + 1e-8)
    return par


def predice_flotante(par, X):
    W1, b1, W2, b2 = par
    h = np.maximum(X / 64.0 @ W1.T + b1, 0)
    return np.argmax(h @ W2.T + b2, 1), h


def cuantifica(par, X):
    W1, b1, W2, b2 = par
    q1 = int(math.floor(math.log2(127 / np.abs(W1).max())))
    q2 = int(math.floor(math.log2(127 / np.abs(W2).max())))
    _, h = predice_flotante(par, X)
    qh = int(math.floor(math.log2(255 / np.percentile(h, 99.9))))
    P = {"w1": [int(v) for v in np.round(W1 * 2 ** q1).ravel()],
         "b1": [int(v) for v in np.round(b1 * 2 ** (q1 + 6))],
         "w2": [int(v) for v in np.round(W2 * 2 ** q2).ravel()],
         "b2": [int(v) for v in np.round(b2 * 2 ** (q2 + qh))],
         "S1": q1 + 6 - qh}
    assert P["S1"] >= 0
    return P, {"q1": q1, "q2": q2, "qh": qh}


def escribe(P):
    def hexs(vals, bits):
        return "".join(f"{v & ((1 << bits) - 1):0{bits // 4}x}\n" for v in vals)
    rtl = AQUI / "rtl"
    (rtl / "pesos1.hex").write_text(hexs(P["w1"], 8))
    (rtl / "sesgos1.hex").write_text(hexs(P["b1"], 24))
    (rtl / "pesos2.hex").write_text(hexs(P["w2"], 8))
    (rtl / "sesgos2.hex").write_text(hexs(P["b2"], 24))
    (rtl / "red.vh").write_text(f"// lo escribe entrena.py: desplazamiento de la capa oculta\n"
                                f"localparam S1 = {P['S1']};\n")


def main():
    Xe, ye, _ = conjunto(2000, SEMILLA)          # 8000 tramas de entrenamiento
    Xp, yp, _ = conjunto(500, SEMILLA + 1)       # 2000 de prueba, con otra semilla
    par = entrenar(Xe, ye)
    P, esc = cuantifica(par, Xe)
    escribe(P)
    pf, _ = predice_flotante(par, Xp)
    pi = np.array([modelo.red(list(f), P)[0] for f in Xp])
    conf = np.zeros((4, 4), dtype=int)
    for a, b in zip(yp, pi):
        conf[a, b] += 1
    res = {"exactitud_flotante": float((pf == yp).mean()), "exactitud_entera": float((pi == yp).mean()),
           "coinciden": float((pf == pi).mean()), "confusion_entera": conf.tolist(),
           "parametros": 8 * 4 + 8 + 4 * 8 + 4, "escalas": esc, "S1": P["S1"],
           "flotante": {"W1": par[0].tolist(), "b1": par[1].tolist(), "W2": par[2].tolist(), "b2": par[3].tolist()},
           "tramas": {"entrenamiento": len(ye), "prueba": len(yp)}}
    (AQUI / "red.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n")
    print(json.dumps({k: res[k] for k in ("exactitud_flotante", "exactitud_entera", "coinciden", "S1", "escalas",
                                          "confusion_entera")}))


if __name__ == "__main__":
    main()
