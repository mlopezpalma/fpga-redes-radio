"""Modelo de 17-e9: la media exponencial de 17a con carga: con carga = 1 (y x_val = 1) acc toma x·2^G."""
W, K, G = 16, 4, 4
LATENCIA = 2


def media_exp_carga(entradas, W=W, K=K, G=G):
    """entradas: lista de (x_val, x, carga) por ciclo. Devuelve (y, y_val) tras cada flanco."""
    acc, v1, y, y_val, sal = 0, 0, None, 0, []
    for val, x, carga in entradas:
        y, y_val = (acc + (1 << (G - 1))) >> G, v1
        if val:
            acc = x << G if carga else acc + (((x << G) - acc) >> K)
        v1 = val
        sal.append((y, y_val))
    return sal
