"""Modelo del ejercicio 9: el I2S de 30a con ranuras de S bits (trama de 2S periodos de bclk)."""
W, S, DIV = 16, 16, 4


def trama(izq, der, w=W, s=S):
    def ranura(v):
        v &= (1 << w) - 1
        return [(v >> (w - 1 - k)) & 1 if k < w else 0 for k in range(s)]
    return ranura(izq) + ranura(der)


def serie(muestras, w=W, s=S):
    """(lrck, sd_out) en cada periodo desde el reset; el periodo 0 lleva el último bit de la trama anterior."""
    sal, previo = [], 0
    for izq, der in muestras:
        t = trama(izq, der, w, s)
        sal.append((0, previo))
        sal += [(int(j >= s), t[j - 1]) for j in range(1, 2 * s)]
        previo = t[-1]
    return sal


def con_signo(v, w):
    return v - (1 << w) if v >> (w - 1) else v


def recibe(bits, w=W, s=S):
    p, sal = 2 * s, []
    for k in range(1, (len(bits) - 1) // p + 1):
        t = bits[(k - 1) * p + 1:k * p + 1]
        sal.append((con_signo(int("".join(map(str, t[:w])), 2), w),
                    con_signo(int("".join(map(str, t[s:s + w])), 2), w)))
    return sal
