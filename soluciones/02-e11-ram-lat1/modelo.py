"""Modelo de la RAM del ejercicio 11: la de 02b sin registro de salida (latencia 1)."""
LATENCIA = 1   # la dirección de lectura entra en un flanco y el dato sale en el siguiente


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
    return salida
