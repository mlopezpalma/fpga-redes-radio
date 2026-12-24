"""Banco de la solución 20-e11 (conmutador sin burbuja): el de 20b con su modelo y sus cotas.

En cada ciclo el banco pone las entradas (fuentes con VALID y huecos al azar, destinos con READY
al azar), compara todas las salidas con modelo.Conmutador y aplica el flanco al modelo. Un marcador
independiente comprueba que cada dato llega una sola vez, a su destino y sin mezclar paquetes.
Pruebas: aleatoria (semilla 2020), crossbar frente a bus compartido y arbitraje (espera y reparto).
"""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

M, S, DW = 4, 2, 16
MEDIDAS = None      # la solución no escribe evidencia del capítulo


class Banco:
    """Fuentes, destinos, modelo y marcador."""

    def __init__(self, dut, semilla):
        self.dut, self.rng = dut, random.Random(semilla)
        self.mod = modelo.Conmutador(M, S)
        self.activo, self.dest, self.paquete, self.pos = [False] * M, [0] * M, [[]] * M, [0] * M
        self.valid = [0] * M
        self.desde, self.primero = [0] * M, [False] * M
        self.cuenta = [0] * M                    # datos creados por cada maestro
        self.pend = {(m, s): [] for m in range(M) for s in range(S)}   # datos aún no llegados
        self.dueno_sal = [None] * S              # paquete en curso en cada salida
        self.servidos, self.esperas = [0] * M, [[] for _ in range(M)]
        self.por_salida = [0] * S
        self.t = 0
        self.traza = None

    def nuevo(self, m, s, largo):
        datos = []
        for _ in range(largo):
            datos.append((m << 12) | (self.cuenta[m] & 0xFFF))
            self.cuenta[m] += 1
        self.activo[m], self.dest[m], self.paquete[m], self.pos[m] = True, s, datos, 0
        self.desde[m], self.primero[m] = self.t, True
        self.pend[(m, s)] += [(d, k == largo - 1) for k, d in enumerate(datos)]

    async def ciclo(self, carga, destinos, largos, hueco, q, compartido, fija):
        d, rng = self.dut, self.rng
        for m in range(M):
            if not self.activo[m] and rng.random() < carga[m]:
                self.nuevo(m, rng.choice(destinos[m]), rng.choice(largos))
            if self.activo[m] and not self.valid[m]:   # VALID puesto no se baja sin apretón
                self.valid[m] = int(rng.random() >= hueco)
        valid = list(self.valid)                 # VALID de este ciclo
        data = [self.paquete[m][self.pos[m]] if self.activo[m] else 0 for m in range(M)]
        last = [int(self.activo[m] and self.pos[m] == len(self.paquete[m]) - 1) for m in range(M)]
        ready = [int(rng.random() < q) for _ in range(S)]
        d.compartido.value, d.fija.value = compartido, fija
        d.s_tvalid.value = sum(v << m for m, v in enumerate(self.valid))
        d.s_tdest.value = sum(self.dest[m] << m for m in range(M))       # DB = 1
        d.s_tlast.value = sum(v << m for m, v in enumerate(last))
        d.s_tdata.value = sum(x << (DW * m) for m, x in enumerate(data))
        d.m_tready.value = sum(v << s for s, v in enumerate(ready))
        await ReadOnly()
        if self.traza:
            self.traza.muestra()
        # el RTL frente al modelo, señal a señal
        mv, md, ml, mid, sr = self.mod.salidas(self.valid, self.dest, data, last, ready)
        rv, rr = int(d.m_tvalid.value), int(d.s_tready.value)
        rl, rd, ri = int(d.m_tlast.value), int(d.m_tdata.value), int(d.m_tid.value)
        assert rv == sum(v << s for s, v in enumerate(mv)), f"ciclo {self.t}: m_tvalid {rv:b}"
        assert rr == sum(v << m for m, v in enumerate(sr)), f"ciclo {self.t}: s_tready {rr:b}"
        for s in range(S):
            if mv[s]:
                assert (rd >> DW * s & 0xFFFF, rl >> s & 1, ri >> 2 * s & 3) == (md[s], ml[s], mid[s]), \
                    f"ciclo {self.t}: salida {s}"
        # marcador: cada dato que pasa por una salida es el siguiente de su maestro hacia ella
        for s in range(S):
            if mv[s] and ready[s]:
                m = mid[s]
                if self.dueno_sal[s] not in (None, m):
                    assert False, f"ciclo {self.t}: la salida {s} mezcla paquetes"
                cola = self.pend[(m, s)]
                assert cola and cola[0] == (md[s], bool(ml[s])), \
                    f"ciclo {self.t}: dato {md[s]:#x} inesperado en la salida {s}"
                cola.pop(0)
                self.dueno_sal[s] = None if ml[s] else m
                self.por_salida[s] += 1
        for m in range(M):
            if self.valid[m] and sr[m]:
                if self.primero[m]:
                    self.esperas[m].append(self.t - self.desde[m])
                    self.primero[m] = False
                self.servidos[m] += 1
                self.valid[m] = 0
                self.pos[m] += 1
                if self.pos[m] == len(self.paquete[m]):
                    self.activo[m] = False
        self.mod.flanco(valid, self.dest, data, last, ready, compartido, fija)
        await RisingEdge(d.clk)
        self.t += 1

    async def corre(self, ciclos, carga, destinos=None, largos=(4,), hueco=0.0, q=1.0,
                    compartido=0, fija=0, traza=None):
        destinos = destinos or [list(range(S))] * M
        self.traza = Traza(self.dut, traza[1], traza[0]) if traza else None
        for _ in range(ciclos):
            await self.ciclo(carga, destinos, largos, hueco, q, compartido, fija)
        if self.traza:
            self.traza.guarda()
            self.traza = None

    def vacio(self):
        return all(not c for c in self.pend.values())

    def reinicia_medidas(self):
        self.servidos, self.esperas = [0] * M, [[] for _ in range(M)]
        self.por_salida = [0] * S


async def arranca(dut, semilla=2020):
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())
    for n in ("s_tvalid", "s_tdest", "s_tlast", "s_tdata", "m_tready", "compartido", "fija"):
        getattr(dut, n).value = 0
    dut.rst.value = 1
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0
    await RisingEdge(dut.clk)
    return Banco(dut, semilla)


async def vacia(b, **kw):
    """Deja de crear paquetes y espera a que todo llegue."""
    for _ in range(400):
        if b.vacio() and not any(b.activo):
            return
        await b.corre(1, [0.0] * M, **kw)
    assert b.vacio(), "quedan datos sin llegar: " + str({k: len(v) for k, v in b.pend.items() if v})


def guarda(clave, valor):
    if MEDIDAS is None:
        return
    d = json.loads(MEDIDAS.read_text()) if MEDIDAS.exists() else {}
    d[clave] = valor
    MEDIDAS.parent.mkdir(parents=True, exist_ok=True)
    MEDIDAS.write_text(json.dumps(d, indent=1) + "\n", encoding="utf-8")


@cocotb.test(timeout_time=20, timeout_unit="ms")
async def aleatoria(dut):
    """VALID con huecos, READY al azar, largos de 1 a 8 y los cuatro modos: nada se pierde."""
    b = await arranca(dut, 2020)
    for comp, fija in ((0, 0), (1, 0), (0, 1), (1, 1)):
        await b.corre(1500, [0.3] * M, largos=range(1, 9), hueco=0.3, q=0.6,
                      compartido=comp, fija=fija)
        await vacia(b, q=0.6, compartido=comp, fija=fija)
    total = sum(b.cuenta)
    assert b.vacio() and sum(b.servidos) == total, f"{sum(b.servidos)} de {total}"
    dut._log.info(f"aleatoria: {total} datos, todos una vez y en orden")


@cocotb.test(timeout_time=20, timeout_unit="ms")
async def crossbar_y_bus(dut):
    """Dos maestros saturados hacia dos esclavos al azar: caudal agregado de cada estructura."""
    b = await arranca(dut, 2021)
    carga = [1.0, 1.0, 0.0, 0.0]
    res = {}
    for largo in (1, 4, 16):
        for comp in (0, 1):
            await b.corre(100, carga, largos=(largo,), compartido=comp)
            b.reinicia_medidas()
            await b.corre(2000, carga, largos=(largo,), compartido=comp)
            res[f"{'bus' if comp else 'crossbar'}_B{largo}"] = sum(b.servidos) / 2000
            await vacia(b, compartido=comp)
    guarda("caudal", res)
    dut._log.info(str(res))


@cocotb.test(timeout_time=40, timeout_unit="ms")
async def arbitraje(dut):
    """Cuatro maestros hacia el esclavo 0: espera y reparto con turno rotatorio y prioridad fija."""
    b = await arranca(dut, 2022)
    largo, sal = 4, [[0]] * M
    await b.corre(40, [1.0] * M, destinos=sal, largos=(largo,))
    await vacia(b)
    res = {}
    for fija in (0, 1):
        for p in (0.02, 0.04, 0.06, 0.1, 1.0):
            b.reinicia_medidas()
            await b.corre(2500, [p] * M, destinos=sal, largos=(largo,), fija=fija)
            esp = b.esperas
            res[f"{'fija' if fija else 'rotatorio'}_p{p}"] = {
                "servidos": [x / 2500 for x in b.servidos],
                "espera_media": [sum(e) / len(e) if e else None for e in esp],
                "espera_max": [max(e) if e else None for e in esp], "paquetes": [len(e) for e in esp]}
            if p == 1.0:      # saturado: la salida pasa un dato en cada ciclo
                assert sum(b.servidos) >= 2499, f"{sum(b.servidos)} datos en 2500 ciclos"  # 1 de arranque
            if not fija:      # cota del turno rotatorio, ecuación eq:peor-caso sin burbuja
                cota = (M - 1) * largo + 1      # sin el ciclo de arbitraje
                assert all(max(e) <= cota for e in esp if e), f"espera mayor que {cota}"
            await vacia(b, fija=fija)
    guarda("arbitraje", {"largo": largo, "medidas": res})
