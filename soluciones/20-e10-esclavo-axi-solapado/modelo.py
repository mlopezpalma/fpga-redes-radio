"""Modelo de referencia de 20a-esclavo-axi: la memoria AXI4 a nivel de transacción.

Es la especificación del banco: direcciones de cada dato de una ráfaga (FIXED, INCR, WRAP),
carriles de byte válidos, respuestas OKAY/SLVERR y contenido de la memoria. Todo con enteros.
Además, `ilegal()` dice qué reglas de la norma incumple una petición del maestro (4 KB, WRAP, etc.).
"""
FIXED, INCR, WRAP = 0, 1, 2
OKAY, EXOKAY, SLVERR, DECERR = 0, 1, 2, 3


def siguiente(a, longitud, tam, rafaga, aw=16):
    """Dirección del dato siguiente (ecuación eq:direccion). longitud = AxLEN (datos - 1)."""
    nb = 1 << tam
    alin = a & ~(nb - 1)
    masc = (longitud << tam) | (nb - 1)
    if rafaga == FIXED:
        s = a
    elif rafaga == WRAP:
        s = (a & ~masc) | ((alin + nb) & masc)
    else:   # INCR (y el código reservado 3, que se trata como INCR y da SLVERR)
        s = alin + nb
    return s & ((1 << aw) - 1)


def direcciones(a, longitud, tam, rafaga, aw=16):
    """Las longitud + 1 direcciones de la ráfaga."""
    d = [a]
    for _ in range(longitud):
        d.append(siguiente(d[-1], longitud, tam, rafaga, aw))
    return d


def carriles(a, tam, nb_bus):
    """Carriles de byte válidos de un dato en la dirección a (ecuación eq:carril): (primero, último)."""
    nb = 1 << tam
    bajo = a % nb_bus
    alto = (a & ~(nb - 1)) % nb_bus + nb - 1
    return bajo, alto


def strobe_valido(a, tam, nb_bus):
    bajo, alto = carriles(a, tam, nb_bus)
    return sum(1 << k for k in range(bajo, alto + 1))


def ilegal(a, longitud, tam, rafaga, nb_bus=4):
    """Reglas que una petición del maestro incumple (lista vacía si es legal)."""
    m = []
    nb = 1 << tam
    if tam > (nb_bus.bit_length() - 1):
        m.append("AxSIZE mayor que el bus")
    if rafaga == 3:
        m.append("AxBURST reservado")
    if rafaga == WRAP:
        if longitud + 1 not in (2, 4, 8, 16):
            m.append("WRAP de longitud distinta de 2, 4, 8 o 16")
        if a % nb:
            m.append("WRAP con dirección no alineada")
    if rafaga == FIXED and longitud > 15:
        m.append("FIXED de más de 16 datos")
    if rafaga == INCR:
        ultimo = (a & ~(nb - 1)) + longitud * nb + nb - 1
        if a // 4096 != ultimo // 4096:
            m.append("cruza un límite de 4 KB")
    return m


class Memoria:
    """La memoria de 20a: PAL palabras de NB bytes; fuera de ella, SLVERR."""

    def __init__(self, pal=256, nb=4, aw=16):
        self.pal, self.nb, self.aw = pal, nb, aw
        self.bytes = bytearray(pal * nb)

    def _mal(self, tam, rafaga):
        return rafaga == 3 or (1 << tam) > self.nb

    def fuera(self, a):
        return a >= self.pal * self.nb

    def escribe(self, a, longitud, tam, rafaga, datos, strobes, ultimos=None):
        """Devuelve BRESP. ultimos: el WLAST de cada dato (por defecto, el correcto)."""
        ultimos = ultimos or [k == longitud for k in range(longitud + 1)]
        mal = self._mal(tam, rafaga)
        err = False
        for k, d in enumerate(direcciones(a, longitud, tam, rafaga, self.aw)):
            err |= mal or self.fuera(d) or (bool(ultimos[k]) != (k == longitud))
            if mal or self.fuera(d):
                continue
            base = (d // self.nb) * self.nb
            for b in range(self.nb):
                if strobes[k] >> b & 1:
                    self.bytes[base + b] = datos[k] >> (8 * b) & 0xFF
        return SLVERR if err else OKAY

    def palabra(self, a):
        base = (a // self.nb) * self.nb
        return int.from_bytes(self.bytes[base:base + self.nb], "little")

    def lee(self, a, longitud, tam, rafaga):
        """Lista de (RDATA, RRESP, RLAST) de la ráfaga."""
        mal = self._mal(tam, rafaga)
        r = []
        for k, d in enumerate(direcciones(a, longitud, tam, rafaga, self.aw)):
            err = mal or self.fuera(d)
            r.append((0 if err else self.palabra(d), SLVERR if err else OKAY, int(k == longitud)))
        return r
