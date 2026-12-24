"""Maestro y monitor AXI4 para cocotb, escritos a mano para que se vea el protocolo.

El maestro manda AW, W y AR con VALID retrasado al azar (probabilidad p de ponerlo en cada
ciclo) y pone BREADY y RREADY a 1 con probabilidad q. Puesto VALID, no lo baja ni cambia la
carga hasta el apretón. El monitor mira los cinco canales en cada ciclo y comprueba las
reglas que debe cumplir el esclavo: estabilidad de B y R, dependencias entre canales,
número de datos, RLAST, RID y BID. Cuenta además cada dato que pasa: ni se pierde ni se duplica.
"""
import random

import cocotb
from cocotb.triggers import ReadOnly, RisingEdge
from cocotb.utils import get_sim_time

CANALES = {   # canal: (VALID, READY, carga)
    "aw": ("awvalid", "awready", ["awid", "awaddr", "awlen", "awsize", "awburst"]),
    "w": ("wvalid", "wready", ["wdata", "wstrb", "wlast"]),
    "b": ("bvalid", "bready", ["bid", "bresp"]),
    "ar": ("arvalid", "arready", ["arid", "araddr", "arlen", "arsize", "arburst"]),
    "r": ("rvalid", "rready", ["rid", "rdata", "rresp", "rlast"]),
}


def ciclo():
    return round(get_sim_time("ns") / 10)


class Maestro:
    def __init__(self, dut, p=1.0, q=1.0, semilla=20):
        self.dut, self.p, self.q = dut, p, q
        self.rng = random.Random(semilla)
        for v, r, carga in CANALES.values():
            for s in ([v] if v in ("awvalid", "wvalid", "arvalid") else [r]) + (
                    carga if v in ("awvalid", "wvalid", "arvalid") else []):
                getattr(dut, s).value = 0

    async def _espera_azar(self):
        while self.rng.random() >= self.p:
            await RisingEdge(self.dut.clk)

    async def _envia(self, canal, campos):
        """Pone la carga y VALID, y espera al flanco del apretón."""
        v, r, _ = CANALES[canal]
        await self._espera_azar()
        for nombre, x in campos.items():
            getattr(self.dut, nombre).value = x
        getattr(self.dut, v).value = 1
        while True:
            await ReadOnly()
            ok = int(getattr(self.dut, r).value) == 1
            await RisingEdge(self.dut.clk)
            if ok:
                break
        getattr(self.dut, v).value = 0

    async def _recibe(self, canal, fin):
        """READY al azar; devuelve la carga de cada apretón hasta que fin(carga) es cierto."""
        v, r, carga = CANALES[canal]
        lista = []
        while True:
            listo = 1 if self.rng.random() < self.q else 0
            getattr(self.dut, r).value = listo
            await ReadOnly()
            if listo and int(getattr(self.dut, v).value) == 1:
                datos = {c: int(getattr(self.dut, c).value) for c in carga}
                lista.append(datos)
                await RisingEdge(self.dut.clk)
                if fin(datos):
                    getattr(self.dut, r).value = 0
                    return lista
            else:
                await RisingEdge(self.dut.clk)

    async def escribe(self, ident, a, longitud, tam, rafaga, datos, strobes, ultimos=None):
        """Devuelve (BID, BRESP, ciclos desde el primer VALID hasta el apretón de B)."""
        t0 = ciclo()
        ultimos = ultimos or [int(k == longitud) for k in range(longitud + 1)]
        aw = cocotb.start_soon(self._envia("aw", {"awid": ident, "awaddr": a, "awlen": longitud,
                                                  "awsize": tam, "awburst": rafaga}))

        async def datos_w():
            for k in range(longitud + 1):
                await self._envia("w", {"wdata": datos[k], "wstrb": strobes[k], "wlast": ultimos[k]})
        w = cocotb.start_soon(datos_w())
        b = (await self._recibe("b", lambda _: True))[0]
        await aw
        await w
        return b["bid"], b["bresp"], ciclo() - t0

    async def lee(self, ident, a, longitud, tam, rafaga):
        """Devuelve (lista de (RID, RDATA, RRESP, RLAST), ciclos hasta el último dato)."""
        t0 = ciclo()
        ar = cocotb.start_soon(self._envia("ar", {"arid": ident, "araddr": a, "arlen": longitud,
                                                  "arsize": tam, "arburst": rafaga}))
        r = await self._recibe("r", lambda d: d["rlast"] == 1)
        await ar
        return [(x["rid"], x["rdata"], x["rresp"], x["rlast"]) for x in r], ciclo() - t0


class Monitor:
    """Comprueba en cada ciclo las reglas del esclavo y cuenta los datos que pasan."""

    def __init__(self, dut):
        self.dut = dut
        self.errores = []
        self.cuenta = {c: 0 for c in CANALES}       # apretones de cada canal
        self.ultimos_w = 0                          # apretones de W con WLAST
        self.pend_r = []                            # (ARID, datos esperados) en orden
        self.datos_r = 0                            # datos de la ráfaga de R en curso
        self.pend_b = []                            # AWID de las escrituras aceptadas
        self._previo = {}
        cocotb.start_soon(self._vigila())

    def _lee(self, canal):
        v, r, carga = CANALES[canal]
        d = self.dut
        try:
            return (int(getattr(d, v).value), int(getattr(d, r).value),
                    tuple(int(getattr(d, c).value) for c in carga))
        except ValueError:
            return (0, 0, None)

    def _falla(self, txt):
        self.errores.append(f"ciclo {ciclo()}: {txt}")

    async def _vigila(self):
        while True:
            await RisingEdge(self.dut.clk)
            await ReadOnly()
            if int(self.dut.rst.value):
                self._previo = {}
                continue
            ahora = {c: self._lee(c) for c in CANALES}
            for c in ("b", "r"):                       # estabilidad de lo que manda el esclavo
                pv = self._previo.get(c)
                if pv and pv[0] and not pv[1]:
                    if not ahora[c][0]:
                        self._falla(f"{c.upper()}VALID baja sin apretón")
                    elif ahora[c][2] != pv[2]:
                        self._falla(f"la carga de {c.upper()} cambia sin apretón")
            # dependencias: B solo tras AW y el último W; R solo tras AR
            if ahora["b"][0] and (not self.pend_b or self.ultimos_w <= self.cuenta["b"]):
                self._falla("BVALID antes del apretón de AW y del último dato de W")
            if ahora["r"][0] and not self.pend_r:
                self._falla("RVALID sin una lectura pedida")
            # los apretones de este ciclo ocurren en el flanco siguiente: se apuntan ya
            for c, (v, r, carga) in ahora.items():
                if not (v and r):
                    continue
                self.cuenta[c] += 1
                if c == "aw":
                    self.pend_b.append(carga[0])
                elif c == "ar":
                    self.pend_r.append((carga[0], carga[2] + 1))
                elif c == "w" and carga[2]:
                    self.ultimos_w += 1
                elif c == "b" and self.pend_b:
                    ident = self.pend_b.pop(0)
                    if carga[0] != ident:
                        self._falla(f"BID {carga[0]} y AWID {ident}")
                elif c == "r" and self.pend_r:
                    ident, n = self.pend_r[0]
                    self.datos_r += 1
                    if carga[0] != ident:
                        self._falla(f"RID {carga[0]} y ARID {ident}")
                    if carga[3] != (self.datos_r == n):
                        self._falla(f"RLAST={carga[3]} en el dato {self.datos_r} de {n}")
                    if self.datos_r == n:
                        self.pend_r.pop(0)
                        self.datos_r = 0
            self._previo = ahora
