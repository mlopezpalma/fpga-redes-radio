"""Modelo de referencia de 37c-aleatorizador (bit a bit igual que rtl/).

Polinomio x^7 + x^4 + 1 (IEEE 802.11 y DVB). r[k] es el bit de hace k + 1 pasos; t = r[3] xor r[6].
  aditivo:          y = x xor t, y entra t (un LFSR libre que hay que sincronizar con la semilla);
  autosincronizado: y = x xor t, y entra y al aleatorizar, o x (lo recibido) al deshacer.
"""
LATENCIA = 1


def paso(r, x, autosinc, deshacer):
    t = ((r >> 3) ^ (r >> 6)) & 1
    y = x ^ t
    entra = (x if deshacer else y) if autosinc else t
    return ((r << 1) | entra) & 0x7F, y


def procesa(bits, semilla=0x7F, autosinc=0, deshacer=0):
    r, sal = semilla, []
    for x in bits:
        r, y = paso(r, x, autosinc, deshacer)
        sal.append(y)
    return sal


def secuencia_80211(n=127):
    """La secuencia del aleatorizador aditivo con todo unos: los bits que se suman a un mensaje de ceros."""
    return procesa([0] * n)
