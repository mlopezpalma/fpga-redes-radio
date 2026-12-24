"""Modelo de referencia de 45a-am: detector de envolvente de una señal IQ.

Bit a bit igual que rtl/am_envolvente.v y rtl/am_envolvente.vhd. La envolvente
se aproxima con α·max(|I|, |Q|) + β·min(|I|, |Q|), con α = 1 y β = 2^-BS
(BS = 1: β = 1/2). Después, un bloqueador de continua de un polo,
v[n] = v[n-1] - v[n-1]·2^-K + (e[n] - e[n-1])·2^F, quita la portadora y deja
el audio. Enteros de Python; >> sobre negativos es aritmético, como >>>.
"""
W, K, F, BS = 16, 10, 8, 1      # valores por defecto del diseño


def latencia():
    return 4                    # |I|,|Q| → envolvente → bloqueador → audio


def envolvente(i, q, bs=BS):
    ai, aq = abs(i), abs(q)
    return max(ai, aq) + (min(ai, aq) >> bs)


def am(muestras, k=K, f=F, bs=BS):
    """Lista de (envolvente, audio) para una lista de (i, q)."""
    v, e1, sal = 0, 0, []
    for i, q in muestras:
        e = envolvente(i, q, bs)
        v = v - (v >> k) + ((e - e1) << f)
        e1 = e
        sal.append((e, (v + (1 << (f - 1))) >> f))
    return sal
