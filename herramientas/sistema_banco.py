"""Banco cocotb de un sistema de varias IP (herramientas/sistema.py --banco): todo por los puertos de la cadena.

Lo lanza «sistema.py sistemas/SN --banco» con SIS_DESC = la descripción del top (sistema.json, que escribe
sistema.py). Comprueba:
  - registros_id: el ID de cada IP por su AXI4-Lite (cada celda responde en su bus, con su versión);
  - cadena: los estímulos de prueba.entradas por los flujos de entrada de la cadena (tvalid con huecos al azar,
    probabilidad p_valido) y los conduits de prueba.conduits; la salida de la cadena contra la composición de los
    modelo.py de sus IP (prueba.salidas, del modelo.py del sistema), palabra a palabra, con contrapresión al azar en
    tready (probabilidad p_listo); las escrituras de prueba.programa y prueba.despues y las lecturas de
    prueba.registros, por AXI4-Lite. Deja resultado.json con las muestras comparadas y los ciclos.
Relojes: aclk a 10 ns; los de sistema.yaml con su banco_ns. Semilla 24 (o prueba.semilla).
"""
from __future__ import annotations

import importlib.util
import json
import math
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, ReadOnly, RisingEdge, Timer

DESC = json.loads(Path(os.environ["SIS_DESC"]).read_text(encoding="utf-8"))
PR = DESC["prueba"]
SEMILLA = PR.get("semilla", 24)
OKAY = 0


def _v(s):
    try:
        return int(s.value)
    except ValueError:
        return int(str(s.value).replace("x", "0").replace("X", "0").replace("z", "0").replace("Z", "0"), 2)


def _modelo():
    ruta = Path(DESC["sistema"]) / "modelo.py"
    sys.path.insert(0, str(ruta.parent))
    spec = importlib.util.spec_from_file_location("modelo_sistema", ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MODELO = _modelo()


def azar(n, lo, hi, semilla):
    r = random.Random(semilla)
    return [r.randint(lo, hi) for _ in range(n)]


def evalua(expr, ns):
    ns = {"modelo": MODELO, "math": math, "random": random, "azar": azar, **ns}
    if isinstance(expr, str) and "\n" in expr.strip():
        exec(expr, ns)
        return ns["resultado"]
    return eval(expr, ns) if isinstance(expr, str) else expr


def parametros_ns():
    return {f"{c}_{k}": v for c, ps in DESC["parametros"].items() for k, v in ps.items()}


# ---------------------------------------------------------------- AXI4-Lite (el maestro de ip_banco.py, por prefijo)
class _Prefijo:
    def __init__(self, dut, celda):
        self._dut, self._c = dut, celda

    def __getattr__(self, n):
        if n.startswith("s_axi_"):
            return getattr(self._dut, f"{self._c}_{n}")
        return getattr(self._dut, n)


class MaestroAxiLite:
    """VALID retrasado al azar (probabilidad p de ponerlo) y READY de B y R al azar (q), como en ip_banco.py."""

    def __init__(self, dut, rng, p=0.7, q=0.6):
        self.dut, self.rng, self.p, self.q = dut, rng, p, q
        for s in ("awvalid", "wvalid", "bready", "arvalid", "rready", "awaddr", "araddr", "wdata", "wstrb"):
            getattr(dut, "s_axi_" + s).value = 0

    async def _espera(self):
        while self.rng.random() >= self.p:
            await RisingEdge(self.dut.aclk)

    async def _envia(self, campos, valid, ready):
        await self._espera()
        for k, v in campos.items():
            getattr(self.dut, k).value = v
        valid.value = 1
        while True:
            await ReadOnly()
            ok = int(ready.value) == 1
            await RisingEdge(self.dut.aclk)
            if ok:
                break
        valid.value = 0

    async def _recibe(self, valid, ready, campos):
        while True:
            r = 1 if self.rng.random() < self.q else 0
            ready.value = r
            await ReadOnly()
            if r and int(valid.value):
                datos = {c: _v(getattr(self.dut, c)) for c in campos}
                await RisingEdge(self.dut.aclk)
                ready.value = 0
                return datos
            await RisingEdge(self.dut.aclk)

    async def escribe(self, desp, dato, strb=0xF):
        d = self.dut
        aw = cocotb.start_soon(self._envia({"s_axi_awaddr": desp}, d.s_axi_awvalid, d.s_axi_awready))
        w = cocotb.start_soon(self._envia({"s_axi_wdata": dato & 0xFFFFFFFF, "s_axi_wstrb": strb}, d.s_axi_wvalid,
                                          d.s_axi_wready))
        b = await self._recibe(d.s_axi_bvalid, d.s_axi_bready, ["s_axi_bresp"])
        await aw
        await w
        return b["s_axi_bresp"] == OKAY

    async def lee(self, desp):
        d = self.dut
        ar = cocotb.start_soon(self._envia({"s_axi_araddr": desp}, d.s_axi_arvalid, d.s_axi_arready))
        r = await self._recibe(d.s_axi_rvalid, d.s_axi_rready, ["s_axi_rdata", "s_axi_rresp"])
        await ar
        return r["s_axi_rdata"], r["s_axi_rresp"] == OKAY


class Registros:
    """Los registros de todas las celdas por nombre: «celda.REG» o «celda.REG.CAMPO»."""

    def __init__(self, dut, rng):
        self.m, self.mapa = {}, {}
        for c, info in DESC["celdas"].items():
            self.m[c] = MaestroAxiLite(_Prefijo(dut, c), rng)
            self.mapa[c] = {r["nombre"]: r for r in json.loads(Path(info["doc"]).read_text())["registros"]}

    def _campo(self, nombre):
        partes = nombre.split(".")
        c, r = partes[0], self.mapa[partes[0]][partes[1]]
        if len(partes) == 3:
            f = next(x for x in r["campos"] if x["nombre"] == partes[2])
        elif len(r["campos"]) == 1:
            f = r["campos"][0]
        else:
            f = {"lsb": 0, "msb": 31}
        return c, r, f

    async def escribe(self, nombre, valor):
        c, r, f = self._campo(nombre)
        mask = ((1 << (f["msb"] - f["lsb"] + 1)) - 1) << f["lsb"]
        if f.get("acceso") in ("w1c", "pulso"):
            v = mask if valor else 0
        else:
            actual, _ = await self.m[c].lee(r["desp"])
            v = (actual & ~mask) | ((int(valor) << f["lsb"]) & mask)
        ok = await self.m[c].escribe(r["desp"], v)
        assert ok, f"escribir {nombre}: respuesta de error"

    async def lee(self, nombre):
        c, r, f = self._campo(nombre)
        v, ok = await self.m[c].lee(r["desp"])
        assert ok, f"leer {nombre}: respuesta de error"
        return (v >> f["lsb"]) & ((1 << (f["msb"] - f["lsb"] + 1)) - 1)


# ---------------------------------------------------------------- arranque
async def arranca(dut):
    cocotb.start_soon(Clock(dut.aclk, 10, unit="ns").start())
    for r, ns in DESC["relojes"].items():
        cocotb.start_soon(Clock(getattr(dut, r), ns, unit="ns").start())
    dut.aresetn.value = 0
    for r in DESC["relojes"]:
        getattr(dut, f"{r}_aresetn").value = 0
    for ruta, f in DESC["flujos"].items():
        if f["modo"] == "esclavo":
            getattr(dut, f["prefijo"] + "_tvalid").value = 0
            getattr(dut, f["prefijo"] + "_tdata").value = 0
            if f["uw"]:
                getattr(dut, f["prefijo"] + "_tuser").value = 0
        else:
            getattr(dut, f["prefijo"] + "_tready").value = 0
    for ruta, c in DESC["conduits"].items():
        if c["dir"] == "input":
            getattr(dut, c["puerto"]).value = (PR.get("reposo") or {}).get(ruta, 0)
    for _ in range(20):
        await RisingEdge(dut.aclk)
    await Timer(1, unit="ns")
    dut.aresetn.value = 1
    for r in DESC["relojes"]:
        getattr(dut, f"{r}_aresetn").value = 1
    for _ in range(10):
        await RisingEdge(dut.aclk)


def reloj_de(dut, f):
    return getattr(dut, f["reloj"]) if f.get("reloj") else dut.aclk


async def fuente(dut, f, palabras, rng, p):
    """Las palabras por un flujo de entrada, con huecos al azar en tvalid."""
    clk = reloj_de(dut, f)
    pre = f["prefijo"]
    mask = (1 << f["dw"]) - 1
    for w in palabras:
        dato, user = (w if isinstance(w, (tuple, list)) else (w, 0))
        while rng.random() >= p:
            getattr(dut, pre + "_tvalid").value = 0
            await RisingEdge(clk)
        getattr(dut, pre + "_tdata").value = int(dato) & mask
        if f["uw"]:
            getattr(dut, pre + "_tuser").value = int(user) & ((1 << f["uw"]) - 1)
        getattr(dut, pre + "_tvalid").value = 1
        while True:
            await ReadOnly()
            ok = int(getattr(dut, pre + "_tready").value)
            await RisingEdge(clk)
            if ok:
                break
    getattr(dut, pre + "_tvalid").value = 0


async def sumidero(dut, f, n, rng, p, recogidas):
    """Recoge n palabras de un flujo de salida con tready al azar."""
    clk = reloj_de(dut, f)
    pre = f["prefijo"]
    while len(recogidas) < n:
        r = 1 if rng.random() < p else 0
        getattr(dut, pre + "_tready").value = r
        await ReadOnly()
        if r and int(getattr(dut, pre + "_tvalid").value):
            d = _v(getattr(dut, pre + "_tdata"))
            u = _v(getattr(dut, pre + "_tuser")) if f["uw"] else None
            l = _v(getattr(dut, pre + "_tlast")) if f["last"] else None
            recogidas.append((d, u, l))
        await RisingEdge(clk)
    getattr(dut, pre + "_tready").value = 0


async def conduit_por_ciclo(dut, puertos, clk, valores):
    for v in valores:
        vs = v if isinstance(v, (tuple, list)) else (v,)
        for p, x in zip(puertos, vs):
            p.value = int(x)
        await RisingEdge(clk)


async def conduit_por_flanco(dut, puerto, flanco, valores):
    puerto.value = int(valores[0])
    for v in valores[1:]:
        await RisingEdge(flanco)
        puerto.value = int(v)


def _puerto_conduit(ruta):
    return DESC["conduits"][ruta]["puerto"]


# ---------------------------------------------------------------- pruebas
@cocotb.test()
async def registros_id(dut):
    """El ID de cada IP, leído por su AXI4-Lite."""
    await arranca(dut)
    regs = Registros(dut, random.Random(SEMILLA))
    for c, info in DESC["celdas"].items():
        v = await regs.lee(f"{c}.ID")
        assert v == int(info["id"], 16), f"{c}: ID {v:#x}, se esperaba {info['id']}"


@cocotb.test()
async def cadena(dut):
    """La cadena entera contra la composición de los modelos, con huecos y contrapresión al azar."""
    await arranca(dut)
    rng = random.Random(SEMILLA)
    regs = Registros(dut, random.Random(SEMILLA + 1))
    ns = parametros_ns()
    for paso in PR.get("programa") or []:
        for k, v in paso.items():
            await regs.escribe(k, evalua(v, ns))
    entradas = {}
    for ruta, expr in (PR.get("entradas") or {}).items():
        entradas[ruta] = evalua(expr, {**ns, "entradas": entradas})
    cond = {}
    for c in PR.get("conduits") or []:
        cond[c.get("nombre", c.get("puerto") or c["puertos"][0])] = evalua(c["valores"], {**ns, "entradas": entradas})
    esperadas = {ruta: evalua(expr, {**ns, "entradas": entradas, "conduits": cond})
                 for ruta, expr in (PR.get("salidas") or {}).items()}
    p_val, p_lis = PR.get("p_valido", 0.6), PR.get("p_listo", 0.5)
    tareas, recog = [], {}
    for ruta, ws in entradas.items():
        tareas.append(cocotb.start_soon(fuente(dut, DESC["flujos"][ruta], ws, random.Random(rng.random()), p_val)))
    for c in PR.get("conduits") or []:
        vals = cond[c.get("nombre", c.get("puerto") or c["puertos"][0])]
        if "puertos" in c:
            ps = [getattr(dut, _puerto_conduit(p)) for p in c["puertos"]]
            clk = getattr(dut, c["reloj"]) if c.get("reloj") else dut.aclk
            cocotb.start_soon(conduit_por_ciclo(dut, ps, clk, vals))
        else:
            cocotb.start_soon(conduit_por_flanco(dut, getattr(dut, _puerto_conduit(c["puerto"])),
                                                 getattr(dut, _puerto_conduit(c["flanco"])), vals))
    sums = []
    for ruta, ws in esperadas.items():
        recog[ruta] = []
        sums.append(cocotb.start_soon(sumidero(dut, DESC["flujos"][ruta], len(ws), random.Random(rng.random()),
                                               p_lis, recog[ruta])))
    ciclo = 0
    tope = PR.get("ciclos", 200000)
    despues = PR.get("despues") or []
    espera = PR.get("espera", 0)
    paso_c = 16      # se mira cada 16 ciclos de aclk (la simulación de una cámara VGA son millones de ciclos)
    while ciclo < tope and not (all(len(recog[r]) >= len(esperadas[r]) for r in esperadas)
                                and all(t.done() for t in tareas)):
        if despues and ciclo >= espera:
            for paso in despues:
                for k, v in paso.items():
                    await regs.escribe(k, evalua(v, ns))
            despues = []
        await ClockCycles(dut.aclk, paso_c)
        ciclo += paso_c
    cola = PR.get("cola", 0)      # ciclos tras la última entrada (lo que aún está dentro de la cadena)
    if cola:
        await ClockCycles(dut.aclk, cola)
        ciclo += cola
    res = {"ciclos": ciclo, "semilla": SEMILLA, "p_valido": p_val, "p_listo": p_lis, "flujos": {}, "registros": {}}
    malos = []
    for ruta, ws in esperadas.items():
        f = DESC["flujos"][ruta]
        mask = (1 << f["dw"]) - 1
        got = recog[ruta]
        n_ok, primero = 0, None
        for k, (e, g) in enumerate(zip(ws, got)):
            ed, eu = (e[0], e[1]) if isinstance(e, (tuple, list)) else (e, None)
            bien = (int(ed) & mask) == g[0] and (eu is None or (int(eu) & ((1 << f["uw"]) - 1)) == g[1])
            n_ok += bien
            if not bien and primero is None:
                primero = {"palabra": k, "esperada": [int(ed) & mask, eu], "recibida": list(g[:2])}
        res["flujos"][ruta] = {"esperadas": len(ws), "recibidas": len(got), "iguales": n_ok, "primer_error": primero,
                               "tlast": sum(1 for g in got if g[2])}
        if len(got) < len(ws) or n_ok < len(ws):
            malos.append(f"{ruta}: {n_ok} de {len(ws)} iguales ({len(got)} recibidas); primer error {primero}")
    res["entradas"] = {r: len(w) for r, w in entradas.items()}
    res["conduits"] = {r: len(v) for r, v in cond.items()}
    for nombre, expr in (PR.get("registros") or {}).items():
        v = await regs.lee(nombre)
        e = int(evalua(expr, {**ns, "entradas": entradas})) if not isinstance(expr, int) else expr
        res["registros"][nombre] = {"leido": v, "esperado": e}
        if v != e:
            malos.append(f"{nombre} = {v}, se esperaba {e}")
    res["errores"] = malos
    (Path(os.environ["SIS_DESC"]).parent / "resultado.json").write_text(json.dumps(res, ensure_ascii=False, indent=1))
    assert not malos, "; ".join(malos)
