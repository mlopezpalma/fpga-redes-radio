"""Entrena la red 784-32-10 del capítulo 53 con MNIST, la cuantifica y escribe rtl/.

1. Coma flotante: x = píxel/255, h = ReLU(W1 x + b1), z = W2 h + b2, softmax y entropía
   cruzada; retropropagación escrita a mano (la del capítulo), SGD con momento y paso en coseno, semilla 48.
2. Comprobación del gradiente: derivada analítica frente a diferencias centradas.
3. Cuantificación tras el entrenamiento (PTQ) a b bits, de 8 a 2: pesos simétricos por capa,
   s_w = max|W|/(2^(b-1) - 1); x sin signo de 8 bits (s_x = 1/255); h sin signo de b bits con
   s_h = s_w1·s_x·2^S1, de modo que la requantización es un desplazamiento; S1 se elige con
   10 000 imágenes de entrenamiento (calibración).
4. Entrenamiento consciente de la cuantificación (QAT): la misma cuantificación en el paso
   hacia delante y el estimador directo (STE) en el paso hacia atrás, 6 épocas desde la red
   en coma flotante.
Todas las precisiones se miden con la red en enteros de modelo.red sobre las 10 000 imágenes
de prueba. Escribe rtl/ (la red PTQ de 8 bits), red_float.npz y resultados.json.
Uso (desde repo/): ~/.venvs/fpga/bin/python hdl/53a-mlp-mnist/entrena.py
"""
import json
import sys
import time
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
import mnist  # noqa: E402
import modelo  # noqa: E402

SEMILLA = 48
EPOCAS, LOTE, ETA, MOMENTO = 20, 64, 0.05, 0.9
EPOCAS_QAT, ETA_QAT = 6, 0.005
BITS = [8, 6, 5, 4, 3, 2]


# ---------------------------------------------------------------- coma flotante
def adelante(X, W1, b1, W2, b2):
    z1 = X @ W1.T + b1
    h = np.maximum(z1, 0)
    z2 = h @ W2.T + b2
    return z1, h, z2


def softmax(z):
    e = np.exp(z - z.max(axis=1, keepdims=True))
    return e / e.sum(axis=1, keepdims=True)


def perdida(z2, y):
    p = softmax(z2)
    return float(-np.mean(np.log(p[np.arange(len(y)), y] + 1e-12)))


def gradientes(X, y, W1, b1, W2, b2, cuant=None):
    """Retropropagación de la entropía cruzada media del lote (ecuaciones del capítulo)."""
    if cuant is None:
        z1, h, z2 = adelante(X, W1, b1, W2, b2)
        pasa = z1 > 0
        V1, V2 = W1, W2
    else:
        z1, h, z2, pasa, V1, V2 = cuant(X, W1, b1, W2, b2)
    n = len(y)
    d2 = softmax(z2)
    d2[np.arange(n), y] -= 1.0
    d2 /= n                                   # δ2 = (p - e_y)/n
    gW2, gb2 = d2.T @ h, d2.sum(0)
    d1 = (d2 @ V2) * pasa                     # δ1 = (W2ᵀ δ2) ⊙ 1[z1 > 0]
    gW1, gb1 = d1.T @ X, d1.sum(0)
    return gW1, gb1, gW2, gb2, z2


def precision_float(X, y, red):
    return float(np.mean(np.argmax(adelante(X, *red)[2], 1) == y))


def ritmo(eta, ep, epocas):
    """Paso de aprendizaje de la época ep (de 0 a epocas - 1): coseno de eta a casi 0."""
    return eta * 0.5 * (1 + np.cos(np.pi * ep / epocas))


def entrena(X, y, Xt, yt, red, epocas, eta, rng, cuant=None, registro=None, ep0=0, total=None):
    W1, b1, W2, b2 = [a.copy() for a in red]
    vel = [np.zeros_like(a) for a in (W1, b1, W2, b2)]
    for ep in range(epocas):
        t0 = time.time()
        e = ritmo(eta, ep0 + ep, total or epocas)
        orden = rng.permutation(len(y))
        perd = []
        for k in range(0, len(y), LOTE):
            i = orden[k:k + LOTE]
            *g, z2 = gradientes(X[i], y[i], W1, b1, W2, b2, cuant)
            perd.append(perdida(z2, y[i]))
            for v, gi, a in zip(vel, g, (W1, b1, W2, b2)):
                v *= MOMENTO
                v -= e * gi
                a += v
        if registro is not None:
            registro.append({"epoca": ep + 1, "perdida": float(np.mean(perd)),
                             "prec_prueba": precision_float(Xt, yt, (W1, b1, W2, b2)),
                             "segundos": round(time.time() - t0, 2)})
            print(registro[-1], flush=True)
    return W1, b1, W2, b2


# ---------------------------------------------------------------- cuantificación
def escala_w(W, b):
    return float(np.max(np.abs(W))) / ((1 << (b - 1)) - 1)


def cuant_w(W, s, b):
    m = (1 << (b - 1)) - 1
    return np.clip(np.round(W / s), -m, m).astype(np.int64)


def a_enteros(red, b, S1):
    """Red real → (W1q, b1q, S1, W2q, b2q) con pesos de b bits y h de b bits."""
    W1, b1, W2, b2 = red
    s1, s2, sx = escala_w(W1, b), escala_w(W2, b), 1 / 255
    sh = s1 * sx * 2.0 ** S1
    W1q, W2q = cuant_w(W1, s1, b), cuant_w(W2, s2, b)
    b1q = np.round(b1 / (s1 * sx)).astype(np.int64) + (1 << (S1 - 1) if S1 > 0 else 0)
    b2q = np.round(b2 / (s2 * sh)).astype(np.int64)
    return W1q, b1q, S1, W2q, b2q


def elige_S1(red, b, Xc, yc):
    """S1 que da la mejor precisión en la calibración, alrededor del que no recorta nada."""
    W1, b1 = red[0], red[1]
    s1 = escala_w(W1, b)
    hmax = float(np.max(np.maximum(Xc / 255 @ W1.T + b1, 0)))
    S0 = int(np.ceil(np.log2(hmax / (((1 << b) - 1) * s1 / 255))))
    mejor = None
    for S in range(max(S0 - 3, 0), S0 + 1):
        pr = float(np.mean(modelo.red(Xc, *a_enteros(red, b, S), ba=b)[0] == yc))
        if mejor is None or pr > mejor[1]:
            mejor = (S, pr)
    return mejor[0], S0


def precision_entera(red, b, S1, X, y):
    return float(np.mean(modelo.red(X, *a_enteros(red, b, S1), ba=b)[0] == y))


def cuantificador_qat(b, S1):
    """Paso hacia delante cuantificado (igual que la red en enteros) y máscara del STE."""
    def cuant(X, W1, b1, W2, b2):
        s1, s2 = escala_w(W1, b), escala_w(W2, b)
        V1, V2 = cuant_w(W1, s1, b) * s1, cuant_w(W2, s2, b) * s2   # STE: ∂V/∂W = 1
        sh = s1 / 255 * 2.0 ** S1
        z1 = X @ V1.T + b1
        hq = np.clip(np.floor(z1 / sh + 0.5), 0, (1 << b) - 1)
        pasa = (z1 > 0) & (z1 < ((1 << b) - 1) * sh)                 # STE recortado
        h = hq * sh
        z2 = h @ V2.T + b2
        return z1, h, z2, pasa, V1, V2
    return cuant


# ---------------------------------------------------------------- todo
def main():
    rng = np.random.default_rng(SEMILLA)
    Xe8, ye = mnist.cargar("train")
    Xt8, yt = mnist.cargar("test")
    Xe, Xt = Xe8 / 255.0, Xt8 / 255.0
    ye, yt = ye.astype(np.int64), yt.astype(np.int64)
    Xc8, yc = Xe8[:10000], ye[:10000]
    N0, N1, N2 = modelo.N0, modelo.N1, modelo.N2
    red0 = (rng.normal(0, np.sqrt(2 / N0), (N1, N0)), np.zeros(N1),
            rng.normal(0, np.sqrt(2 / N1), (N2, N1)), np.zeros(N2))
    res = {"semilla": SEMILLA, "epocas": EPOCAS, "lote": LOTE, "eta": ETA, "momento": MOMENTO,
           "epocas_qat": EPOCAS_QAT, "eta_qat": ETA_QAT, "n_entrena": len(ye), "n_prueba": len(yt)}

    # 1. coma flotante
    curva = []
    t0 = time.time()
    red = entrena(Xe, ye, Xt, yt, red0, EPOCAS, ETA, rng, registro=curva)
    res["segundos_entrena"] = round(time.time() - t0, 1)
    res["curva"] = curva
    res["prec_float"] = precision_float(Xt, yt, red)
    res["prec_float_entrena"] = precision_float(Xe, ye, red)

    # 2. comprobación del gradiente (pocas imágenes, 30 pesos de cada matriz)
    i = rng.choice(len(ye), 16, replace=False)
    g = gradientes(Xe[i], ye[i], *red)[:4]
    comp = []
    for m, (gi, nombre) in enumerate(((g[0], "W1"), (g[2], "W2"))):
        A = red[2 * m]
        for _ in range(30):
            idx = tuple(rng.integers(0, s) for s in A.shape)
            if nombre == "W1":
                while np.all(Xe[i][:, idx[1]] == 0):      # píxel siempre negro: gradiente nulo
                    idx = tuple(rng.integers(0, s) for s in A.shape)
            eps, guarda = 1e-5, A[idx]
            A[idx] = guarda + eps
            lp = perdida(adelante(Xe[i], *red)[2], ye[i])
            A[idx] = guarda - eps
            lm = perdida(adelante(Xe[i], *red)[2], ye[i])
            A[idx] = guarda
            comp.append([nombre, float(gi[idx]), (lp - lm) / (2 * eps)])
    res["gradiente"] = comp
    res["grad_err_rel_max"] = max(abs(a - n) / max(abs(a) + abs(n), 1e-12) for _, a, n in comp)

    # 3. PTQ
    res["ptq"], res["qat"], res["S1"] = {}, {}, {}
    for b in BITS:
        S1, S0 = elige_S1(red, b, Xc8, yc)
        res["ptq"][b] = precision_entera(red, b, S1, Xt8, yt)
        res["S1"][f"ptq{b}"] = [S1, S0]
        print("PTQ", b, S1, res["ptq"][b], flush=True)
    # la red del hardware: PTQ de 8 bits
    S1, _ = elige_S1(red, 8, Xc8, yc)
    W1q, b1q, S1, W2q, b2q = a_enteros(red, 8, S1)
    modelo.escribe(W1q, b1q, S1, W2q, b2q)
    clase, _, z, h = modelo.inferencia(Xt8)
    a1 = Xt8.astype(np.int64) @ W1q.T + b1q
    res["hw"] = {"S1": S1, "prec": float(np.mean(clase == yt)), "s_w1": escala_w(red[0], 8),
                 "s_w2": escala_w(red[2], 8), "a1_max": int(np.abs(a1).max()),
                 "z_max": int(np.abs(z).max()), "h_max": int(h.max()),
                 "h_sat": float(np.mean(h == 255)), "h_cero": float(np.mean(h == 0)),
                 "w1_max": int(np.abs(W1q).max()), "b1_max": int(np.abs(b1q).max()),
                 "coinciden_float": float(np.mean(clase == np.argmax(adelante(Xt, *red)[2], 1)))}

    # 4. QAT
    curvas_qat = {}
    for b in BITS:
        S1, _ = elige_S1(red, b, Xc8, yc)
        rq = red
        reg = []
        for ep in range(EPOCAS_QAT):
            rq = entrena(Xe, ye, Xt, yt, rq, 1, ETA_QAT, rng, cuant=cuantificador_qat(b, S1),
                         ep0=ep, total=EPOCAS_QAT)
            S1, _ = elige_S1(rq, b, Xc8, yc)
            reg.append(precision_entera(rq, b, S1, Xt8, yt))
        res["qat"][b] = reg[-1]
        res["S1"][f"qat{b}"] = S1
        curvas_qat[b] = reg
        print("QAT", b, S1, reg, flush=True)
    res["curvas_qat"] = curvas_qat

    np.savez_compressed(AQUI / "red_float.npz", W1=red[0], b1=red[1], W2=red[2], b2=red[3])
    (AQUI / "resultados.json").write_text(json.dumps(res, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
