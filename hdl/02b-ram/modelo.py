"""Modelo de referencia de la RAM de doble puerto simple (igual que rtl/ram.v y rtl/ram.vhd)."""
LATENCIA = 2   # un ciclo de la matriz de la BRAM y otro del registro de salida


def ram(entradas, AW=10):
    """entradas: lista de (we, waddr, wdata, re, raddr) por ciclo.
    Devuelve (rdata, rval) tras cada flanco; rdata es None mientras no se ha leído nada (X en el HDL).
    Si se lee y se escribe la misma dirección en el mismo ciclo, sale el dato anterior (lectura primero)."""
    mem, rdata, salida = {}, None, []
    for we, waddr, wdata, re, raddr in entradas:
        if re:
            rdata = mem.get(raddr)       # None: posición nunca escrita (X en el HDL)
        if we:
            mem[waddr] = wdata
        salida.append((rdata, int(bool(re))))
    # el registro de salida retrasa un ciclo el dato y la validez
    return [(None, 0)] + salida[:-1]
