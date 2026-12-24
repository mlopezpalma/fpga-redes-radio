"""Modelo de 17-e8: la media exponencial de 17a con K elegido en cada muestra (entrada k, 0 … 2^KB − 1)."""
W, G, KB = 16, 8, 3
LATENCIA = 2


def media_exp_k(entradas, W=W, G=G):
    """entradas: lista de (x_val, x, k) por ciclo. Devuelve (y, y_val) tras cada flanco."""
    acc, v1, y, y_val, sal = 0, 0, None, 0, []
    for val, x, k in entradas:
        y, y_val = (acc + (1 << (G - 1))) >> G, v1
        if val:
            acc = acc + (((x << G) - acc) >> k)
        v1 = val
        sal.append((y, y_val))
    return sal
