"""Simulaciones del capítulo 60 (radio cognitiva) con los modelos bit a bit → evidencia/60-sim.json.

  - ruido: 2000 bandas de solo ruido del ADC por el espectrómetro (FFT de 28a) de 60b: histograma de los
    bins frente a la Gamma(M) y Pfa del CFAR de 60a por bin, en todos los bins y lejos de 0 y de N/2;
  - pfa: 20 000 espectros de ruido de modelo.espectro_ruido de 60a y la Pfa frente al umbral TQ;
  - pd: probabilidad de detección por canal con el espectrómetro y el CFAR, cinco clases de −9 a 12 dB
    (una señal por banda, 40 bandas por punto);
  - rasgos: medias de los ocho rasgos por clase frente a la SNR, de datos/rasgos.npz de 60b.
El banco del diseño (tb/test_cfar.py y tb/test_radio.py) comprueba que el HDL coincide bit a bit con estos
modelos; aquí se usan para medir con muchas más muestras. Semilla fija: 54. Tarda unos minutos.
Uso: python calculos/cap60_sim.py [ruido|pfa|pd|rasgos ...]
"""
import importlib.util
import json
import sys
import time
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parents[1]
SALIDA = REPO / "evidencia" / "60-sim.json"
B54 = REPO / "hdl" / "60b-radio-cognitiva"
sys.path.insert(0, str(B54))


def _modelo(ruta, nombre):
    spec = importlib.util.spec_from_file_location(nombre, REPO / ruta / "modelo.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


CF = _modelo("hdl/60a-cfar", "modelo_60a")
RC = _modelo("hdl/60b-radio-cognitiva", "modelo_60b")
import banda  # noqa: E402


def yz(S):
    """Y y Z de los bins KMIN…KMAX de un espectro (vectorizado)."""
    S = np.asarray(S, dtype=np.int64)
    k = np.arange(CF.KMIN, CF.KMAX + 1)
    Z = sum(S[(k - CF.G - i) % CF.N] + S[(k + CF.G + i) % CF.N] for i in range(1, CF.H + 1))
    return S[k], Z


def ruido(n=2000, semilla=54):
    rng = np.random.default_rng(semilla)
    Ys, Zs, bins1 = [], [], []
    for _ in range(n):
        x = np.clip(np.round(banda.SIGMA * rng.standard_normal(1024)), -2048, 2047).astype(np.int64)
        S = RC.espectro(x)
        Y, Z = yz(S)
        Ys.append(Y)
        Zs.append(Z)
        X = np.fft.fft(x[:128])                    # una trama, sin acumular (M = 1), para el histograma
        bins1 += list(np.abs(X[8:57]) ** 2)
    Y, Z = np.array(Ys), np.array(Zs)
    k = np.arange(CF.KMIN, CF.KMAX + 1)
    dentro = (k >= 8) & (k <= 56)
    det = (Y << CF.FT) > CF.TQ * Z
    medias = Y[:, dentro].mean()
    h8, b8 = np.histogram(Y[:, dentro].ravel() / medias * CF.M, bins=60, range=(0, 24), density=True)
    b1 = np.array(bins1) / np.mean(bins1)
    h1, e1 = np.histogram(b1, bins=60, range=(0, 6), density=True)
    return {"n": n, "pfa_todos": float(det.mean()), "pfa_dentro": float(det[:, dentro].mean()),
            "ensayos_todos": int(det.size), "ensayos_dentro": int(det[:, dentro].size),
            "falsas_por_bin": det.sum(axis=0).tolist(),
            "hist8": h8.tolist(), "bordes8": b8.tolist(), "hist1": h1.tolist(), "bordes1": e1.tolist()}


def pfa(n=20000, semilla=54):
    rng = np.random.default_rng(semilla)
    Ys, Zs = [], []
    for S in CF.espectro_ruido(rng, n):
        Y, Z = yz(S)
        Ys.append(Y)
        Zs.append(Z)
    Y, Z = np.array(Ys).ravel(), np.array(Zs).ravel()
    tqs = list(range(40, 141, 4)) + [CF.TQ]
    return {"n": n, "ensayos": int(Y.size), "tq": tqs,
            "pfa": [float(np.mean((Y << CF.FT) > t * Z)) for t in tqs]}


def pd(por_punto=40, semilla=54):
    rng = np.random.default_rng(semilla)
    snrs = list(range(-9, 13))
    res = {c: [] for c in RC.CLASES}
    for clase in RC.CLASES:
        for snr in snrs:
            n = 0
            for _ in range(por_punto):
                j = int(rng.integers(2, banda.CANALES))
                x = banda.banda([(clase, j, float(snr))], 1024, rng)
                _, m = RC.ocupacion(x)
                n += (m >> (j - 1)) & 1
            res[clase].append(n / por_punto)
    return {"snr": snrs, "por_punto": por_punto, "pd": res}


def rasgos():
    d = np.load(B54 / "datos" / "rasgos.npz")
    X, y, s = d["Xe"].astype(float), d["ye"], d["se"]
    tramos = [(-5, 0), (0, 5), (5, 10), (10, 15), (15, 20)]
    medias = {}
    for c, nombre in enumerate(RC.CLASES):
        medias[nombre] = [[float(X[(y == c) & (s >= a) & (s < b), k].mean()) for (a, b) in tramos]
                          for k in range(8)]
    i = np.random.default_rng(54).choice(len(X), 1500, replace=False)
    return {"tramos": tramos, "medias": medias,
            "muestra": {f"f{k}": X[i, k].tolist() for k in range(8)} | {"y": y[i].tolist(), "snr": s[i].tolist()}}


if __name__ == "__main__":
    que = sys.argv[1:] or ["ruido", "pfa", "pd", "rasgos"]
    previo = json.loads(SALIDA.read_text(encoding="utf-8")) if SALIDA.exists() else {}
    for q in que:
        t0 = time.time()
        previo[q] = {"ruido": ruido, "pfa": pfa, "pd": pd, "rasgos": rasgos}[q]()
        print(q, "hecho en", round(time.time() - t0), "s", file=sys.stderr)
        SALIDA.write_text(json.dumps(previo, ensure_ascii=False) + "\n", encoding="utf-8")
