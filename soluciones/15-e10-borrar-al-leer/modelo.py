"""Ejercicio 15.10: modelo de 15a con lectura destructiva (la consulta escribe 0 en la casilla).\n\nModelo de referencia de 15a-histograma

Modelo de referencia de 15a-histograma, ciclo a ciclo (igual que rtl/histograma.v y .vhd).

histograma(entradas, B, W) recibe una lista de (rst, val, dato, lee, dir) por ciclo y devuelve, tras cada flanco,
(cuenta, val_cuenta, listo); cuenta es None mientras el registro guarda una X. Con anticipa=False se quita el
registro de anticipación: es el diseño con el fallo de lectura tras escritura (para la figura del capítulo).
"""


def histograma(entradas, B=10, W=18, anticipa=True, estado=None):
    MAX = (1 << W) - 1
    s = dict(estado) if estado else {
        "mem": {}, "borrando": None, "ptr": None, "q": None, "a1": None, "v1": None, "r1": None,
        "aw": None, "nw": None, "vw": None, "cuenta": None, "val_cuenta": None, "listo": None}
    salida = []
    for rst, val, dato, lee, dr in entradas:
        mem = s["mem"]
        # parte combinacional (valores antes del flanco)
        fwd = anticipa and s["vw"] == 1 and s["aw"] == s["a1"]
        viejo = s["nw"] if fwd else s["q"]
        nuevo = None if viejo is None else (MAX if viejo == MAX else viejo + 1)
        we = (s["borrando"] == 1) or (s["v1"] == 1) or (s["r1"] == 1)
        wa = s["ptr"] if s["borrando"] == 1 else s["a1"]
        wd = 0 if (s["borrando"] == 1 or s["r1"] == 1) else nuevo
        ra = dato if val else dr
        listo = s["listo"] == 1
        n = dict(s)
        # flanco: memoria (lectura del valor anterior)
        n["q"] = mem.get(ra)
        if we:
            mem = dict(mem)
            mem[wa] = wd
        n["mem"] = mem
        n["a1"] = ra
        n["v1"] = int(bool(val) and listo)
        n["r1"] = int(bool(lee) and not val and listo)
        n["aw"], n["nw"], n["vw"] = wa, wd, int(we)
        n["cuenta"] = viejo
        n["val_cuenta"] = s["r1"]
        if rst:
            n.update(borrando=1, ptr=0, listo=0, v1=0, r1=0, vw=0, val_cuenta=0)
        elif s["borrando"] == 1:
            n["ptr"] = (s["ptr"] + 1) % (1 << B)
            if s["ptr"] == (1 << B) - 1:
                n["borrando"], n["listo"] = 0, 1
        s = n
        salida.append((s["cuenta"], s["val_cuenta"], s["listo"]))
    if estado is not None:
        estado.clear()
        estado.update(s)
    return salida


def cuentas(muestras, B=10, W=18, anticipa=True):
    """Histograma final de una ráfaga de muestras seguidas (una por ciclo) tras el borrado: lista de 2^B cuentas."""
    est = {}
    ent = [(1, 0, 0, 0, 0)] + [(0, 0, 0, 0, 0)] * ((1 << B) + 1)
    ent += [(0, 1, m, 0, 0) for m in muestras] + [(0, 0, 0, 0, 0)] * 3
    histograma(ent, B, W, anticipa, est)
    return [est["mem"].get(k, 0) for k in range(1 << B)]


if __name__ == "__main__":
    import random
    r = random.Random(1)
    m = [r.randrange(8) for _ in range(200)]
    c = cuentas(m, B=3)
    print(c, [m.count(k) for k in range(8)])
    print(cuentas([5] * 50, B=3, anticipa=False))
