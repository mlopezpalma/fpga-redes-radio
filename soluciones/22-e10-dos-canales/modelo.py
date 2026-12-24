"""Modelo de 22-e10-dos-canales (22a con CTRL[3] = DOS y un segundo SDO), ciclo a ciclo y con enteros: es la especificación del RTL.

Registrador(): estado de captura_adc tras cada flanco. flanco(escritura, sdo, tready) avanza un ciclo con lo que
el RTL ve antes del flanco: la escritura AXI-Lite que confirma (registro, dato, wstrb) o None, el bit SDO del ADC y
TREADY. lee(n) da (RDATA, RRESP) del registro n en ese ciclo. AdcSerie() es el ADC (AD7476A): responde a CS_N y
SCLK con cuatro ceros y los 12 bits de cada muestra.
También: las cifras del capítulo (frecuencia de SCLK, duración de una conversión y frecuencia de muestreo máxima).
"""
OKAY, SLVERR = 0, 2
ID = 0x22A0_0100
REG = {"ID": 0, "CTRL": 1, "DIVISOR": 2, "PERIODO": 3, "LONGITUD": 4, "ESTADO": 5, "MUESTRAS": 6, "PERDIDAS": 7}


def ciclos_conversion(div: int) -> int:
    """Ciclos de clk con CS_N a 0: un semiperiodo inicial, 16 periodos de SCLK y el último semiperiodo."""
    return div * (1 + 2 * 16)


def periodo_minimo(div: int) -> int:
    """PERIODO más corto sin pedir una conversión con la anterior en marcha (un ciclo en reposo con CS_N alto)."""
    return ciclos_conversion(div) + 2


def f_sclk(f_clk: float, div: int) -> float:
    return f_clk / (2 * div)


class Registrador:
    def __init__(self):
        self.en = self.patron = self.irq_en = self.dos = 0
        self.sr1, self.pend, self.pend_dato = 0, 0, 0
        self.divisor, self.periodo, self.longitud = 4, 1000, 256
        self.perdida = 0
        self.muestras = self.perdidas = 0
        self.t = 0
        # SPI
        self.estado, self.cnt, self.n, self.sr = "REPOSO", 0, 0, 0
        self.cs_n, self.sclk, self.listo = 1, 1, 0
        # flujo
        self.tvalid, self.tdata, self.tlast = 0, 0, 0
        self.n_trama, self.cuenta_patron, self.perdida_set = 0, 0, 0

    def irq(self) -> int:
        return self.irq_en & self.perdida

    def lee(self, n: int):
        v = {0: ID, 1: self.dos << 3 | self.irq_en << 2 | self.patron << 1 | self.en, 2: self.divisor, 3: self.periodo,
             4: self.longitud, 5: self.perdida, 6: self.muestras, 7: self.perdidas}[n & 7]
        return v, OKAY

    def flanco(self, esc, sdo: int, tready: int, sdo1: int = 0):
        # valores de antes del flanco
        en, listo, dato = self.en, self.listo, self.sr & 0xFFF
        dato1, pend, dos = self.sr1 & 0xFFF, self.pend, self.dos
        libre = (not self.tvalid) or tready
        inicia = en and self.t == 0
        tvalid = self.tvalid
        muestra = self.cuenta_patron if self.patron else dato
        muestra1 = (~self.cuenta_patron & 0xFFF) if self.patron else dato1
        ultima = self.n_trama + 1 >= self.longitud
        perdida_set = self.perdida_set
        # temporizador
        self.t = 0 if (not en or self.t + 1 >= self.periodo) else self.t + 1
        # SPI
        self.listo = 0
        fin = self.cnt + 1 >= self.divisor
        if self.estado == "REPOSO":
            if inicia:
                self.cs_n, self.cnt, self.n, self.estado = 0, 0, 0, "ALTO"
        elif self.estado == "ALTO":
            if fin:
                self.cnt = 0
                if self.n == 16:
                    self.cs_n, self.listo, self.estado = 1, 1, "REPOSO"
                else:
                    self.sclk, self.estado = 0, "BAJO"
                    self.sr = ((self.sr << 1) | sdo) & 0xFFFF
                    self.sr1 = ((self.sr1 << 1) | sdo1) & 0xFFFF
                    self.n += 1
            else:
                self.cnt += 1
        else:
            if fin:
                self.cnt, self.sclk, self.estado = 0, 1, "ALTO"
            else:
                self.cnt += 1
        # flujo
        self.perdida_set = 0
        if tvalid and tready:
            self.tvalid = 0
        if listo and en:
            self.cuenta_patron = (self.cuenta_patron + 1) & 0xFFF
            if not libre or pend:
                self.perdidas = (self.perdidas + 1) & 0xFFFF_FFFF
                self.perdida_set = 1
            else:
                self.tdata, self.tvalid, self.tlast = muestra, 1, int(ultima)
                self.n_trama = 0 if ultima else self.n_trama + 1
                self.muestras = (self.muestras + 1) & 0xFFFF_FFFF
                self.pend, self.pend_dato = dos, muestra1
        elif pend and libre:
            self.tdata, self.tvalid, self.tlast = 0x8000 | self.pend_dato, 1, int(ultima)
            self.n_trama = 0 if ultima else self.n_trama + 1
            self.muestras = (self.muestras + 1) & 0xFFFF_FFFF
            self.pend = 0
        if not en:
            self.n_trama = 0
            self.pend = 0
        # registros (la escritura confirmada en este flanco)
        resp = None
        if esc is not None:
            reg, d, strb = esc
            m = sum(0xFF << (8 * i) for i in range(4) if strb >> i & 1)
            wm = d & m

            def mezcla(viejo, ancho):
                k = (1 << ancho) - 1
                return (viejo & ~m & k) | (wm & k)
            if reg == 1:
                self.en = (self.en & ~m & 1) | (wm & 1)
                self.patron = ((self.patron << 1 & ~m | wm) >> 1) & 1
                self.irq_en = ((self.irq_en << 2 & ~m | wm) >> 2) & 1
                self.dos = ((self.dos << 3 & ~m | wm) >> 3) & 1
            elif reg == 2:
                self.divisor = mezcla(self.divisor, 8)
            elif reg == 3:
                self.periodo = mezcla(self.periodo, 24)
            elif reg == 4:
                self.longitud = mezcla(self.longitud, 16)
            elif reg == 5:
                self.perdida &= ~wm & 1
            resp = OKAY
        if perdida_set:
            self.perdida = 1
        return resp


class AdcSerie:
    """AD7476A: con CS_N a 0 saca cuatro ceros y 12 bits, el más significativo primero; un bit nuevo al bajar
    CS_N y otro en cada bajada de SCLK. Se llama tras cada flanco de clk con CS_N y SCLK."""

    def __init__(self, valores):
        self.valores, self.k = list(valores), 0
        self.cs_n, self.sclk, self.palabra, self.bit = 1, 1, 0, 15
        self.sdo = 0
        self.dados = []

    def paso(self, cs_n: int, sclk: int) -> int:
        if self.cs_n and not cs_n:                  # empieza una conversión
            v = self.valores[self.k % len(self.valores)] & 0xFFF
            self.k += 1
            self.dados.append(v)
            self.palabra, self.bit = v, 15
            self.sdo = self.palabra >> self.bit & 1
        elif not cs_n and self.sclk and not sclk:   # bajada de SCLK: siguiente bit
            self.bit = max(self.bit - 1, 0)
            self.sdo = self.palabra >> self.bit & 1
        self.cs_n, self.sclk = cs_n, sclk
        return self.sdo
