"""Modelo de 49-e10: la corrección muestra a muestra (I retrasado una muestra válida y, si se pide, I y Q
intercambiados). La primera I retrasada vale 0, como el registro tras el reset."""


def corrige(muestras, cambia, retrasa):
    sal, i_ant = [], 0
    for i, q in muestras:
        ia = i_ant if retrasa else i
        i_ant = i
        sal.append((q, ia) if cambia else (ia, q))
    return sal
