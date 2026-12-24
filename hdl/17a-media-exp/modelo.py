"""Modelo de referencia de 17a-media-exp: media exponencial con signo, en enteros.

Es la especificación que el capítulo 17 pide a la IA. En cada flanco con x_val:
    acc <- acc + ((x·2^G - acc) >>> K)     acc = y·2^G, W+G bits con signo
La diferencia necesita W+G+1 bits; acc no sale de [MIN·2^G, MAX·2^G].
Un ciclo después, redondeada al más cercano (empates hacia arriba):
    y <- (acc + 2^(G-1)) >>> G,  y_val <- x_val del ciclo anterior.
Latencia 2; rst (síncrono) borra acc y las validez; y no tiene reset.
En Python, >> con negativos es aritmético, como >>> en Verilog.
"""
W, K, G = 16, 4, 4
LATENCIA = 2


def media_exp(entradas, W=W, K=K, G=G):
    """entradas: (x_val, x) por ciclo. Devuelve (y, y_val) tras cada flanco."""
    acc, v1, y, y_val, sal = 0, 0, None, 0, []
    lo = -(1 << (W - 1)) << G                 # MIN·2^G
    hi = ((1 << (W - 1)) - 1) << G            # MAX·2^G
    for val, x in entradas:
        # registros de salida: con el acc de antes del flanco
        y, y_val = (acc + (1 << (G - 1))) >> G, v1
        if val:
            acc = acc + (((x << G) - acc) >> K)
            assert lo <= acc <= hi, "acc sale de [MIN·2^G, MAX·2^G]"
        v1 = val
        sal.append((y, y_val))
    return sal


def respuesta_escalon(n, x=1 << 10, K=K, G=G):
    """y en las n muestras que siguen a un escalón x desde cero."""
    s = media_exp([(1, x)] * (n + LATENCIA), K=K, G=G)
    return [y for y, v in s if v][:n]
