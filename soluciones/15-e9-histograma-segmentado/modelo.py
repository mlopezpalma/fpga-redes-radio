"""Banco del ejercicio 15.9 (15a segmentado):
ciclo como rtl/histograma.v. Entradas (rst, val, dato, lee, dir) por ciclo; salidas (cuenta, val_cuenta, listo)."""


def histograma(entradas, B=10, W=18, estado=None):
    MAX = (1 << W) - 1
    s = dict(estado) if estado else {k: None for k in (
        "borrando", "ptr", "q", "a1", "v1", "r1", "a2", "v2", "r2", "c2", "aw", "nw", "vw", "cuenta",
        "val_cuenta", "listo")}
    s.setdefault("mem", {})
    if s["mem"] is None:
        s["mem"] = {}
    salida = []
    for rst, val, dato, lee, dr in entradas:
        mem = s["mem"]
        c2 = s["c2"]
        nuevo = None if c2 is None else (MAX if c2 == MAX else c2 + 1)
        we = s["borrando"] == 1 or s["v2"] == 1
        wa = s["ptr"] if s["borrando"] == 1 else s["a2"]
        wd = 0 if s["borrando"] == 1 else nuevo
        if we and wa == s["a1"]:
            viejo = wd
        elif s["vw"] == 1 and s["aw"] == s["a1"]:
            viejo = s["nw"]
        else:
            viejo = s["q"]
        ra = dato if val else dr
        listo = s["listo"] == 1
        n = dict(s)
        n["q"] = mem.get(ra)
        if we:
            mem = dict(mem)
            mem[wa] = wd
        n["mem"] = mem
        n["a1"], n["v1"], n["r1"] = ra, int(bool(val) and listo), int(bool(lee) and not val and listo)
        n["a2"], n["v2"], n["r2"], n["c2"] = s["a1"], s["v1"], s["r1"], viejo
        n["aw"], n["nw"], n["vw"] = wa, wd, int(we)
        n["cuenta"], n["val_cuenta"] = s["c2"], s["r2"]
        if rst:
            n.update(borrando=1, ptr=0, listo=0, v1=0, r1=0, v2=0, r2=0, vw=0, val_cuenta=0)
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
