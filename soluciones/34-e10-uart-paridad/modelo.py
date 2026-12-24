"""Modelo del ejercicio 10 (8E1), ciclo a ciclo: el de hdl/34a-uart con el bit de paridad.

El ciclo 0 es el primer flanco de reloj con rst = 0. Las salidas registradas en el flanco n
se apuntan con el número n.
"""
F_CLK, BAUD, OS, ACC = 27_000_000, 115_200, 16, 16


def incremento(f_clk=F_CLK, baud=BAUD, os_=OS, acc=ACC):
    """INC = OS·BAUD·2^ACC / F_CLK redondeado, como el localparam del Verilog."""
    return (os_ * baud * (1 << acc) + f_clk // 2) // f_clk


def ticks(n, inc=None, acc=ACC):
    """tick[k] tras el flanco k: el acarreo de (k + 1)·INC."""
    inc = incremento() if inc is None else inc
    return [((k + 1) * inc >> acc) - (k * inc >> acc) for k in range(n)]


def simula(n, tx=(), rxd=None, os_=OS, inc=None, acc=ACC):
    """Simula n ciclos.
    tx: bytes que se ofrecen con tx_val desde el ciclo 0, uno tras otro (tx_val baja al acabar).
    rxd: lista de n niveles de la entrada (1 = reposo) o None.
    Devuelve (txd[n], aceptados[(ciclo, byte)], recibidos[(ciclo, byte o None si error)])."""
    inc = incremento() if inc is None else inc
    tk = ticks(n, inc, acc)
    rxd = rxd or [1] * n
    cola = list(tx)
    # registros, con su valor tras el reset
    tick, txd, ocupado, trama, quedan, ctx = 0, 1, 0, 0, 0, 0
    sinc, estado, crx, nbit, sr, par = 0b11, 0, 0, 0, 0, 0
    salida_txd, aceptados, recibidos = [], [], []
    for c in range(n):
        # ---- emisor (usa el tick registrado del ciclo anterior)
        if not ocupado:
            if cola:
                p = bin(cola[0]).count('1') & 1
                trama, quedan, ctx, ocupado = 0x400 | (p << 9) | (cola[0] << 1), 11, 0, 1
                aceptados.append((c, cola.pop(0)))
        elif tick:
            if ctx == 0:
                if quedan == 0:
                    ocupado = 0
                else:
                    txd, trama, quedan = trama & 1, trama >> 1, quedan - 1
            ctx = (ctx + 1) % os_
        # ---- receptor
        rx = sinc >> 1
        if tick:
            if estado == 0:
                if not rx:
                    estado, crx = 1, 0
            elif estado == 1:
                if crx == os_ // 2 - 1:
                    estado, crx, nbit = (0 if rx else 2), 0, 0
                else:
                    crx += 1
            elif estado == 2:
                if crx == os_ - 1:
                    sr = (rx << 7) | (sr >> 1)
                    nbit += 1
                    if nbit == 8:
                        estado = 4
                crx = (crx + 1) % os_
            elif estado == 4:
                if crx == os_ - 1:
                    par = rx ^ (bin(sr).count('1') & 1)
                    estado = 3
                crx = (crx + 1) % os_
            else:
                if crx == os_ - 1:
                    estado = 0
                    recibidos.append((c, (None if not rx else ('par' if par else sr))))
                crx = (crx + 1) % os_
        sinc = ((sinc << 1) | rxd[c]) & 0b11
        tick = tk[c]
        salida_txd.append(txd)
    return salida_txd, aceptados, recibidos


def onda(bytes_, periodo, inicio, n, fin_alto=True):
    """Nivel por ciclo de un emisor ideal: tramas 8E1 seguidas (el bit 8 de un byte invierte su paridad), bits de `periodo` ciclos (real),
    la primera desde el ciclo `inicio` (real). Redondea cada flanco al ciclo siguiente."""
    v = [1] * n
    t = inicio
    for b in bytes_:
        bits = [0] + [(b >> i) & 1 for i in range(8)] + [(bin(b & 0xFF).count('1') ^ (b >> 8)) & 1] + [1]
        for x in bits:
            a, z = int(-(-t // 1)), int(-(-(t + periodo) // 1))
            for c in range(max(a, 0), min(z, n)):
                v[c] = x
            t += periodo
    return v


def periodo_bit(inc=None, os_=OS, acc=ACC):
    """Ciclos de reloj por bit del receptor: OS·2^ACC / INC (número real)."""
    inc = incremento() if inc is None else inc
    return os_ * (1 << acc) / inc


def tolerancia(os_, n_bits=10):
    """Desajuste máximo de reloj (fracción) que admite el receptor: (1/2 − 1/OS) / (n − 1/2)."""
    return (0.5 - 1 / os_) / (n_bits - 0.5)

