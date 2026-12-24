"""Modelo del detector de 1011 (rtl/detector.v): estados, salida de Moore y salida de Mealy, ciclo a ciclo.

El estado es la longitud del prefijo de PATRON reconocido al final de la entrada (0 a 4). La tabla de
transiciones se calcula como en el algoritmo de Knuth-Morris-Pratt, así que sirve para otro patrón.
"""
PATRON = "1011"


def transiciones(patron=PATRON):
    """delta[s][x]: el prefijo más largo del patrón que es sufijo de patron[:s] + x."""
    k = len(patron)
    delta = []
    for s in range(k + 1):
        fila = []
        for x in "01":
            t = (patron[:s] + x)[-k:] if s == k else patron[:s] + x
            n = min(len(t), k)
            while n and t[len(t) - n:] != patron[:n]:
                n -= 1
            fila.append(n)
        delta.append(fila)
    return delta


def detector(bits, patron=PATRON):
    """Devuelve (estados, moore, mealy): el estado al empezar cada ciclo y las dos salidas en ese ciclo."""
    delta, k = transiciones(patron), len(patron)
    s, est, mo, me = 0, [], [], []
    for x in bits:
        est.append(s)
        mo.append(int(s == k))
        me.append(int(s == k - 1 and x == int(patron[-1])))
        s = delta[s][x]
    return est, mo, me


if __name__ == "__main__":
    for s, f in enumerate(transiciones()):
        print(s, f)
