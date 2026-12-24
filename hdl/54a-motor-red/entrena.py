"""Entrena y cuantifica la red grande del motor 54a: 784-256-128-10 con MNIST (entrenamiento corto en CPU).

Coma flotante de 32 bits, ReLU en las capas ocultas, softmax y entropía cruzada; retropropagación
escrita a mano como en 53a, SGD con momento 0,9, lotes de 64 y paso en coseno desde 0,05, semilla 53.
Cuantificación tras el entrenamiento (PTQ, la del capítulo 53): pesos simétricos de 8 bits por capa,
entrada de 8 bits sin signo (s_x = 1/255) y activaciones de 8 bits sin signo con
s_salida = s_w · s_entrada · 2^S, de modo que cada requantización es un desplazamiento; cada S se elige,
capa a capa, con 10 000 imágenes de entrenamiento (calibración). Precisión medida con la red en enteros
de modelo.red sobre las 10 000 imágenes de prueba.
Escribe red_grande.npz y resultados.json.   Uso (desde repo/): python hdl/54a-motor-red/entrena.py
"""
import json
import sys
import time
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import modelo  # noqa: E402
import redes  # noqa: E402

SEMILLA = 53
TAMANOS = [784, 256, 128, 10]
EPOCAS, LOTE, ETA, MOMENTO = 8, 64, 0.05, 0.9


def adelante(X, red):
    hs = [X]
    for l, (W, b) in enumerate(red):
        z = hs[-1] @ W.T + b
        hs.append(z if l == len(red) - 1 else np.maximum(z, 0))
    return hs


def entrena(X, y, Xt, yt, rng):
    red = [(rng.standard_normal((m, n)).astype(np.float32) * np.float32(np.sqrt(2 / n)),
            np.zeros(m, np.float32)) for n, m in zip(TAMANOS[:-1], TAMANOS[1:])]
    vel = [(np.zeros_like(W), np.zeros_like(b)) for W, b in red]
    curva = []
    for ep in range(EPOCAS):
        t0 = time.time()
        eta = np.float32(ETA * 0.5 * (1 + np.cos(np.pi * ep / EPOCAS)))
        orden = rng.permutation(len(y))
        for k in range(0, len(y), LOTE):
            i = orden[k:k + LOTE]
            hs = adelante(X[i], red)
            z = hs[-1] - hs[-1].max(1, keepdims=True)
            p = np.exp(z)
            p /= p.sum(1, keepdims=True)
            p[np.arange(len(i)), y[i]] -= 1
            delta = p / len(i)                       # δ = (p - e_y)/n
            for l in range(len(red) - 1, -1, -1):
                W, b = red[l]
                gW, gb = delta.T @ hs[l], delta.sum(0)
                if l:
                    delta = (delta @ W) * (hs[l] > 0)   # δ_(l-1) = (Wᵀ δ) ⊙ 1[z > 0]
                vW, vb = vel[l]
                vW *= MOMENTO
                vW -= eta * gW
                vb *= MOMENTO
                vb -= eta * gb
                red[l] = (W + vW, b + vb)
        prec = float(np.mean(np.argmax(adelante(Xt, red)[-1], 1) == yt))
        curva.append({"epoca": ep + 1, "prec_prueba": prec, "segundos": round(time.time() - t0, 2)})
        print(curva[-1], flush=True)
    return red, curva


def a_enteros(red, S):
    """Red real y desplazamientos S de las capas ocultas → capas enteras de modelo.py."""
    capas, s_ent = [], 1 / 255
    for l, (W, b) in enumerate(red):
        ult = l == len(red) - 1
        sw = float(np.max(np.abs(W))) / 127
        Wq = np.clip(np.round(W / sw), -127, 127).astype(np.int64)
        sa = sw * s_ent
        bq = np.round(b / sa).astype(np.int64)
        Sl = 0 if ult else S[l]
        if not ult and Sl > 0:
            bq += 1 << (Sl - 1)                     # redondeo al más próximo, metido en el sesgo
        capas.append({"W": Wq, "b": bq, "S": Sl, "ult": ult})
        s_ent = sa * 2.0 ** Sl
    return capas


def elige_S(red, Xc, yc):
    """Capa a capa: S0 es el menor que no recorta nada; se prueba de S0 − 3 a S0 y se queda el mejor."""
    S = []
    for l in range(len(red) - 1):
        def acc(Sp):
            capas = a_enteros(red, Sp + [0] * (len(red) - 1 - len(Sp)))
            x = Xc.astype(np.int64)
            for c in capas[:len(Sp)]:
                x = np.clip((x @ c["W"].T + c["b"]) >> c["S"], 0, 255)
            return x @ capas[len(Sp)]["W"].T + capas[len(Sp)]["b"]
        amax = int(acc(S).max())
        S0 = max(0, int(np.ceil(np.log2(max(amax, 1) / 255))))
        mejor = None
        for Sl in range(max(S0 - 3, 0), S0 + 1):
            prueba = S + [Sl]
            resto = []
            for _ in range(len(red) - 2 - l):          # las capas siguientes, sin recortar
                a = int(acc(prueba + resto).max())
                resto.append(max(0, int(np.ceil(np.log2(max(a, 1) / 255)))))
            pr = float(np.mean(modelo.red(Xc, a_enteros(red, prueba + resto))[0] == yc))
            if mejor is None or pr > mejor[1]:
                mejor = (Sl, pr)
        S.append(mejor[0])
    return S


def main():
    rng = np.random.default_rng(SEMILLA)
    X8, y = redes.mnist("train")
    Xt8, yt = redes.mnist("test")
    X, Xt = X8.astype(np.float32) / 255, Xt8.astype(np.float32) / 255
    t0 = time.time()
    red, curva = entrena(X, y.astype(np.int64), Xt, yt, rng)
    seg = time.time() - t0
    S = elige_S(red, X8[:10000], y[:10000])
    capas = a_enteros(red, S)
    clase = modelo.red(Xt8, capas)[0]
    res = {"semilla": SEMILLA, "tamanos": TAMANOS, "epocas": EPOCAS, "lote": LOTE, "eta": ETA,
           "momento": MOMENTO, "segundos_entrena": round(seg, 1), "curva": curva,
           "prec_float": curva[-1]["prec_prueba"], "prec_entera": float(np.mean(clase == yt)), "S": S}
    print(res["prec_float"], res["prec_entera"], S, flush=True)
    datos = {"capas": len(capas)}
    for l, c in enumerate(capas):
        datos[f"W{l}"], datos[f"b{l}"], datos[f"S{l}"] = c["W"].astype(np.int8), c["b"], c["S"]
    np.savez_compressed(AQUI / "red_grande.npz", **datos)
    (AQUI / "resultados.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
