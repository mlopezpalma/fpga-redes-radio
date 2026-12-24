"""Banco cocotb genérico de una IP generada por herramientas/ip.py: todo por el bus, nada por dentro.

Lo lanza «ip.py hdl/NNx --banco», una vez por envoltorio (IP_VARIANTE = axi, avalon o wb), con IP_DISENO = la carpeta
del diseño. Lee ip/doc/ip.json (interfaces y mapa) y la sección «prueba» del ip.yaml, y comprueba:
  - registros_reset: todos los registros tras el reset (ID, constantes y valores de reset de rw y w1c); una dirección
    fuera del mapa da SLVERR (AXI) o err (Wishbone), y se lee 0 (Avalon, que no lleva respuesta);
  - registros_escritura: valores al azar (semilla 24) en cada rw, con escrituras de un solo byte (WSTRB, byteenable,
    sel); escribir en una constante no la cambia; escribir fuera del mapa da error;
  - flujo_<nombre>: los estímulos de prueba.flujo por los flujos de entrada (tvalid con huecos al azar) contra lo que
    da modelo.py, con contrapresión al azar en tready (semilla 24), palabra a palabra;
  - conduit_<nombre>: las salidas de conduit, ciclo a ciclo, contra el modelo, desde que arranca el núcleo;
  - interrupcion_<nombre>: con su habilitación a 0 la fuente sube y la interrupción no; a 1, sube; al borrar la fuente
    (escribir 1), baja.
  - secuencia_<nombre>: escrituras, esperas y lecturas por el bus contra el modelo (IP de bus nativo).
Varios relojes: el del bus a 10 ns y los de «relojes» a 7, 13, 17… ns, cada flujo en el suyo. tuser y tlast se
comparan si el modelo los da ((dato, tuser, tlast)); un tlast «@cada K» se comprueba siempre. Los anchos y las
constantes que dependen de un parámetro expuesto se evalúan con los parámetros del banco (prueba.parametros).
Los modelos de bus (AXI4-Lite, Avalon-MM con o sin waitrequest, Wishbone con o sin err) son cortos y están aquí:
cocotbext-axi no está instalado.
Para seguir el arranque y la fuente de una interrupción, el banco mira dos señales dentro de la instancia «ip» del
envoltorio (c_<reg>_<campo>); todo lo que comprueba entra y sale por los puertos del envoltorio.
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
import yaml
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

DIS = Path(os.environ["IP_DISENO"])
VAR = os.environ["IP_VARIANTE"]
DOC = json.loads((DIS / "ip" / "doc" / "ip.json").read_text(encoding="utf-8"))
PRUEBA = (yaml.safe_load((DIS / "ip.yaml").read_text(encoding="utf-8")) or {}).get("prueba") or {}
SEMILLA = 24
OKAY, SLVERR = 0, 2


def _v(señal):
    """Valor entero de una señal; los bits X o Z cuentan como 0 (una salida del núcleo sin reset)."""
    try:
        return int(señal.value)
    except ValueError:
        return int(str(señal.value).replace("x", "0").replace("X", "0").replace("z", "0").replace("Z", "0"), 2)


def _modelo():
    y = yaml.safe_load((DIS / "ip.yaml").read_text(encoding="utf-8"))
    ruta = (DIS / y.get("modelo", "modelo.py")).resolve()
    if not ruta.is_file():
        return None
    sys.path.insert(0, str(ruta.parent))
    spec = importlib.util.spec_from_file_location("modelo_ip", ruta)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


MODELO = _modelo()


def nombres(variante):
    if variante == "axi":
        return {"clk": "aclk", "rst": "aresetn", "rst_bajo": True,
                "s": lambda f: {k: f"s_axis_{f}_t{k}" for k in ("valid", "ready", "data", "last", "user")},
                "m": lambda f: {k: f"m_axis_{f}_t{k}" for k in ("valid", "ready", "data", "last", "user")},
                "irq": lambda i: i, "conduit": lambda c: c,
                "rclk": lambda r: r, "rrst": lambda r: f"{r}_aresetn"}
    if variante == "avalon":
        return {"clk": "clk", "rst": "reset", "rst_bajo": False,
                "s": lambda f: dict(valid=f"asi_{f}_valid", ready=f"asi_{f}_ready", data=f"asi_{f}_data",
                                    last=f"asi_{f}_endofpacket", user=f"asi_{f}_channel", first=f"asi_{f}_startofpacket"),
                "m": lambda f: dict(valid=f"aso_{f}_valid", ready=f"aso_{f}_ready", data=f"aso_{f}_data",
                                    last=f"aso_{f}_endofpacket", user=f"aso_{f}_channel"),
                "irq": lambda i: f"ins_{i}_irq", "conduit": lambda c: f"coe_{c}",
                "rclk": lambda r: r, "rrst": lambda r: f"{r}_reset"}
    return {"clk": "clk", "rst": "rst", "rst_bajo": False,
            "s": lambda f: {k: f"sink_{f}_{k}" for k in ("valid", "ready", "data", "last", "user", "first")},
            "m": lambda f: {k: f"source_{f}_{k}" for k in ("valid", "ready", "data", "last", "user")},
            "irq": lambda i: i, "conduit": lambda c: c,
            "rclk": lambda r: r, "rrst": lambda r: f"{r}_rst"}


NOM = nombres(VAR)
NATIVO = DOC.get("nativo")
PERIODOS = [7, 13, 17, 5]   # ns de los relojes de los otros dominios (el del bus: 10 ns)


def _clog2(n):
    return max(0, (int(n) - 1).bit_length())


def ancho(e, defecto):
    """Valor de un ancho (número o expresión de parámetros expuestos) con los parámetros del banco."""
    if e is None:
        return defecto
    e = str(e)
    if e.isdigit():
        return int(e)
    return int(eval(e.replace("$clog2", "clog2").replace("//", "/").replace("/", "//"), {"__builtins__": {}},
                    {"clog2": _clog2, **parametros()}))


# ---------------------------------------------------------------- modelos de bus
class MaestroAxiLite:
    """El de 13a: VALID retrasado al azar (probabilidad p de ponerlo) y READY de B y R al azar (q)."""

    def __init__(self, dut, rng, p=0.7, q=0.6):
        self.dut, self.rng, self.p, self.q = dut, rng, p, q
        for s in ("awvalid", "wvalid", "bready", "arvalid", "rready", "awaddr", "araddr", "wdata", "wstrb"):
            getattr(dut, "s_axi_" + s).value = 0
        # AXI4 completo (bus nativo axi4): transacciones de un dato, INCR, 4 bytes, ID 0
        for s, v in (("awlen", 0), ("arlen", 0), ("awsize", 2), ("arsize", 2), ("awburst", 1), ("arburst", 1),
                     ("wlast", 1), ("awid", 0), ("arid", 0), ("awlock", 0), ("arlock", 0), ("awcache", 0),
                     ("arcache", 0), ("awprot", 0), ("arprot", 0), ("awqos", 0), ("arqos", 0)):
            if hasattr(dut, "s_axi_" + s):
                getattr(dut, "s_axi_" + s).value = v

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
        w = cocotb.start_soon(self._envia({"s_axi_wdata": dato, "s_axi_wstrb": strb}, d.s_axi_wvalid, d.s_axi_wready))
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


class MaestroAvalon:
    """Avalon-MM: read o write hasta que waitrequest baje (si lo hay); el dato, con la latencia del agente
    (0: cuando baja waitrequest; L: L flancos después) o con readdatavalid."""

    def __init__(self, dut, rng):
        self.dut, self.rng = dut, rng
        self.pf = DOC.get("avalon") or {"espera": False, "latencia": 1, "datovalido": False}
        for s_ in ("address", "read", "write", "writedata", "byteenable"):
            if hasattr(dut, "avs_" + s_):
                getattr(dut, "avs_" + s_).value = 0

    async def _hueco(self):
        while self.rng.random() >= 0.7:
            await RisingEdge(self.dut.clk)

    async def _acepta(self):
        """Espera al flanco en que el agente acepta; devuelve el dato si la latencia es 0."""
        d = self.dut
        while True:
            await ReadOnly()
            listo = not self.pf["espera"] or int(d.avs_waitrequest.value) == 0
            v = _v(d.avs_readdata) if listo and self.pf["espera"] and not self.pf["datovalido"] \
                and self.pf["latencia"] == 0 else None
            await RisingEdge(d.clk)
            if listo:
                return v

    async def escribe(self, desp, dato, strb=0xF):
        d = self.dut
        await self._hueco()
        d.avs_address.value, d.avs_writedata.value = desp >> 2, dato
        if hasattr(d, "avs_byteenable"):
            d.avs_byteenable.value = strb
        d.avs_write.value = 1
        await self._acepta()
        d.avs_write.value = 0
        return True

    async def lee(self, desp):
        d = self.dut
        await self._hueco()
        d.avs_address.value = desp >> 2
        d.avs_read.value = 1
        v = await self._acepta()
        d.avs_read.value = 0
        if v is None:
            if self.pf["datovalido"]:
                while True:
                    await ReadOnly()
                    if int(d.avs_readdatavalid.value):
                        v = _v(d.avs_readdata)
                        await RisingEdge(d.clk)
                        break
                    await RisingEdge(d.clk)
            else:
                for _ in range(max(self.pf["latencia"], 1) - 1):
                    await RisingEdge(d.clk)
                await ReadOnly()
                v = _v(d.avs_readdata)
                await RisingEdge(d.clk)
        return v, True


class MaestroWishbone:
    """Wishbone B4 clásico: CYC y STB hasta ACK o ERR."""

    def __init__(self, dut, rng):
        self.dut, self.rng = dut, rng
        for s in ("cyc_i", "stb_i", "we_i", "adr_i", "sel_i", "dat_i"):
            if hasattr(dut, "wb_" + s):
                getattr(dut, "wb_" + s).value = 0
        self.err = hasattr(dut, "wb_err_o")

    async def _ciclo(self, desp, we, dato=0, sel=0xF):
        d = self.dut
        while self.rng.random() >= 0.7:
            await RisingEdge(d.clk)
        d.wb_adr_i.value, d.wb_we_i.value, d.wb_dat_i.value = desp >> 2, we, dato
        if hasattr(d, "wb_sel_i"):
            d.wb_sel_i.value = sel
        d.wb_cyc_i.value = d.wb_stb_i.value = 1
        while True:
            await RisingEdge(d.clk)
            await ReadOnly()
            if int(d.wb_ack_o.value) or (self.err and int(d.wb_err_o.value)):
                r = (_v(d.wb_dat_o), int(d.wb_ack_o.value) == 1)
                break
        await RisingEdge(d.clk)
        d.wb_cyc_i.value = d.wb_stb_i.value = 0
        return r

    async def escribe(self, desp, dato, strb=0xF):
        return (await self._ciclo(desp, 1, dato, strb))[1]

    async def lee(self, desp):
        return await self._ciclo(desp, 0)


# ---------------------------------------------------------------- flujos y conduits, ciclo a ciclo
class Motor:
    """Un bucle por dominio de reloj: en ReadOnly mira los apretones (valid & ready) y los conduits; tras el flanco
    pone los valid de las fuentes (huecos al azar), los ready de los sumideros (contrapresión al azar) y los bucles.
    Cada palabra recibida es (dato, tuser, tlast); cada una que se manda, un entero o (dato, tuser, tlast)."""

    def __init__(self, dut, rng, p=0.7, q=0.6):
        self.dut, self.rng, self.p, self.q = dut, rng, p, q
        self.fuentes = {f["nombre"]: {"cola": [], "act": None, "s": NOM["s"](f["nombre"]), "f": f}
                        for f in DOC["flujos"]["entrada"]}
        self.sumideros = {f["nombre"]: {"rec": [], "s": NOM["m"](f["nombre"]), "f": f, "listo": 0}
                          for f in DOC["flujos"]["salida"]}
        self.bucle = PRUEBA.get("bucle") or {}
        self.conduits_ent = {}   # conduit de entrada → lista de valores, uno por ciclo de clk
        self.memoria = None
        self.captura = None
        self.ciclo = 0
        for x in list(self.fuentes.values()) + list(self.sumideros.values()):
            f = x["f"]
            f["_ancho"] = ancho(f.get("ancho_e"), f["ancho"])
            f["_dw"] = ancho(f.get("dw_e"), f["dw"])
            f["_uw"] = ancho(f.get("uw_e"), f.get("ancho_usuario") or 0)
        for x in self.fuentes.values():
            getattr(dut, x["s"]["valid"]).value = 0
            getattr(dut, x["s"]["data"]).value = 0
            for k in ("last", "first", "user"):
                if hasattr(dut, x["s"].get(k, "-")):
                    getattr(dut, x["s"][k]).value = 0
        for x in self.sumideros.values():
            getattr(dut, x["s"]["ready"]).value = 0
        for c in DOC["conduits"]:
            if c["dir"] == "input":
                getattr(dut, NOM["conduit"](c["nombre"])).value = int(c.get("reposo") or 0)

    def manda(self, nombre, palabras):
        f = self.fuentes[nombre]["f"]
        m, mu = (1 << f["_dw"]) - 1, (1 << max(f["_uw"], 1)) - 1
        for w in palabras:
            dato, usr, ult = (w + (0, 0))[:3] if isinstance(w, tuple) else (w, 0, 0)
            self.fuentes[nombre]["cola"].append((dato & m, usr & mu, ult & 1))

    def lee_palabra(self, x):
        f, s_ = x["f"], x["s"]
        d = self.dut
        v = _v(getattr(d, s_["data"])) & ((1 << f["_ancho"]) - 1)
        if f.get("signo") and not f.get("carril") and v >> (f["_ancho"] - 1):
            v -= 1 << f["_ancho"]
        u = int(getattr(d, s_["user"]).value) if f.get("upartes") else None
        last = int(getattr(d, s_["last"]).value) if f.get("tiene_last") else None
        return v, u, last

    def arranca_captura(self, senal, ciclos):
        self.captura = {"senal": senal, "n": ciclos, "estado": "espera", "datos": {}}

    def arranca(self):
        dominios = {None: getattr(self.dut, NOM["clk"])}
        for r in DOC.get("relojes") or []:
            dominios[r["nombre"]] = getattr(self.dut, NOM["rclk"](r["nombre"]))
        for nombre, clk in dominios.items():
            cocotb.start_soon(self.corre(nombre, clk))

    async def corre(self, dominio, clk):
        d = self.dut
        fuentes = [x for x in self.fuentes.values() if x["f"].get("reloj") == dominio]
        sumideros = [x for x in self.sumideros.values() if x["f"].get("reloj") == dominio]
        principal = dominio is None
        while True:
            await ReadOnly()
            for x in fuentes:
                if x["act"] is not None and int(getattr(d, x["s"]["ready"]).value):
                    x["act"] = None
            for x in sumideros:
                if x["listo"] and int(getattr(d, x["s"]["valid"]).value):
                    x["rec"].append(self.lee_palabra(x))
            bucle = {ent: int(getattr(d, NOM["conduit"](sal)).value) for ent, sal in self.bucle.items()} \
                if principal else {}
            if principal and self.memoria:
                self.memoria.mira()
            c = self.captura
            if principal and c and c["estado"] == "captura":
                for k in DOC["conduits"]:
                    if k["dir"] == "output":
                        c["datos"].setdefault(k["nombre"], []).append(int(getattr(d, NOM["conduit"](k["nombre"])).value))
                c["n"] -= 1
                if c["n"] == 0:
                    c["estado"] = "fin"
            elif principal and c and c["estado"] == "espera" and int(getattr(d.ip, c["senal"]).value):
                c["estado"] = "captura"
            await RisingEdge(clk)
            if principal:
                self.ciclo += 1
            for x in fuentes:
                if x["act"] is None:
                    if x["cola"] and self.rng.random() < self.p:
                        x["act"] = dato, usr, ult = x["cola"].pop(0)
                        getattr(d, x["s"]["data"]).value = dato
                        if x["f"].get("upartes"):
                            getattr(d, x["s"]["user"]).value = usr
                        if x["f"].get("tiene_last"):
                            getattr(d, x["s"]["last"]).value = ult
                        getattr(d, x["s"]["valid"]).value = 1
                    else:
                        getattr(d, x["s"]["valid"]).value = 0
            for x in sumideros:
                x["listo"] = int(self.rng.random() < self.q)
                getattr(d, x["s"]["ready"]).value = x["listo"]
            for ent, v in bucle.items():
                getattr(d, NOM["conduit"](ent)).value = v
            if principal:
                for c, lista in list(self.conduits_ent.items()):
                    if lista:
                        getattr(d, NOM["conduit"](c)).value = lista.pop(0)
                    else:   # acabada la lista, vuelve al reposo
                        reposo = next((int(x.get("reposo") or 0) for x in DOC["conduits"] if x["nombre"] == c), 0)
                        getattr(d, NOM["conduit"](c)).value = reposo
                        del self.conduits_ent[c]
                if self.memoria:
                    self.memoria.paso(self.ciclo)

    def ocupado(self):
        return any(x["cola"] or x["act"] is not None for x in self.fuentes.values()) or \
            any(self.conduits_ent.values())


class Memoria:
    """Una memoria de ráfagas por conduits (prueba.memoria), como la de 54a: el núcleo pide (pide, dir, lon) y la
    memoria acepta (acepta) y devuelve lon palabras (val, dato) desde latencia ciclos después, una cada «cada»."""

    def __init__(self, dut, cfg, contenido, rng):
        self.dut, self.cfg, self.mem, self.rng = dut, cfg, list(contenido), rng
        self.pendientes, self.acepta = [], 0
        self.p = float(cfg.get("pacepta", 1.0))

    def _s(self, k):
        return getattr(self.dut, NOM["conduit"](self.cfg[k]))

    def mira(self):
        """En ReadOnly, antes del flanco: la petición que verá el flanco."""
        self.vista = (_v(self._s("pide")), _v(self._s("dir")), _v(self._s("lon")))

    def paso(self, t):
        """Tras el flanco t: si aceptó una petición, programa su ráfaga; pone la palabra del ciclo siguiente."""
        pide, a, n = getattr(self, "vista", (0, 0, 0))
        if self.acepta and pide:
            t0 = max([t + int(self.cfg.get("latencia", 1))] + [x[0] + int(self.cfg.get("cada", 1)) for x in self.pendientes[-1:]])
            for k in range(n):
                self.pendientes.append((t0 + k * int(self.cfg.get("cada", 1)), self.mem[a + k] if a + k < len(self.mem) else 0))
        w = next((x for x in self.pendientes if x[0] == t), None)
        if w:
            self.pendientes.remove(w)
        self._s("val").value = int(w is not None)
        self._s("dato").value = w[1] if w else 0
        self.acepta = int(self.rng.random() < self.p)
        self._s("acepta").value = self.acepta


# ---------------------------------------------------------------- utilidades del banco
def azar(n, lo, hi, semilla=21):
    r = random.Random(semilla)
    return [r.randint(lo, hi) for _ in range(n)]


def parametros():
    p = {k: v["valor"] for k, v in DOC["parametros"].items()}
    p.update(PRUEBA.get("parametros") or {})
    return p


def evalua(expr, extra=None, env=None):
    """Una expresión, o un bloque de varias líneas que deja su valor en «resultado». env: un espacio de nombres
    que comparten las expresiones de un mismo caso (lo que define la de entradas lo ve la de salidas)."""
    env = env if env is not None else {}
    env.update({"modelo": MODELO, "azar": azar, "random": random, "math": math, **parametros(), **(extra or {})})
    if "\n" in str(expr).strip():
        exec(str(expr), env)
        return env["resultado"]
    return eval(str(expr), env)


REGS = {r["nombre"]: r for r in DOC["registros"]}


def campo(nombre):
    reg, _, cam = nombre.partition(".")
    r = REGS[reg]
    c = next(c for c in r["campos"] if c["nombre"] == (cam or "VALOR"))
    return r, c


def senal(nombre):
    r, c = campo(nombre)
    return f"c_{r['nombre']}_{c['nombre']}".lower()


def mascara(c):
    return ((1 << (c["msb"] - c["lsb"] + 1)) - 1) << c["lsb"]


async def arranca(dut):
    rng = random.Random(SEMILLA)
    clk = getattr(dut, NOM["clk"])
    cocotb.start_soon(Clock(clk, 10, unit="ns").start())
    resets = [(getattr(dut, NOM["rst"]), NOM["rst_bajo"])]
    for k, r in enumerate(DOC.get("relojes") or []):
        cocotb.start_soon(Clock(getattr(dut, NOM["rclk"](r["nombre"])), PERIODOS[k % len(PERIODOS)], unit="ns").start())
        resets.append((getattr(dut, NOM["rrst"](r["nombre"])), NOM["rst_bajo"]))
    for s_, bajo in resets:
        s_.value = 0 if bajo else 1
    bus = (MaestroAxiLite(dut, rng) if VAR == "axi" else MaestroAvalon(dut, rng) if VAR == "avalon"
           else MaestroWishbone(dut, rng))
    motor = Motor(dut, random.Random(SEMILLA + 1))
    for _ in range(6):
        await RisingEdge(clk)
    for s_, bajo in resets:
        s_.value = 1 if bajo else 0
    motor.arranca()
    for _ in range(3):
        await RisingEdge(clk)
    return bus, motor


async def pon(bus, nombre, valor):
    """Escribe un campo (REG.CAMPO) o un registro entero (REG) leyendo antes: los w1c se escriben a 0."""
    reg, _, cam = nombre.partition(".")
    r = REGS[reg]
    if not cam:
        assert await bus.escribe(r["desp"], valor)
        return
    v, _ = await bus.lee(r["desp"])
    for c in r["campos"]:
        if c["acceso"] in ("w1c", "pulso"):
            v &= ~mascara(c)
    _, c = campo(nombre)
    v = (v & ~mascara(c)) | ((valor << c["lsb"]) & mascara(c))
    assert await bus.escribe(r["desp"], v)


async def programa(bus, prog, env=None):
    """Un diccionario {REG.CAMPO: valor}, una lista [[REG.CAMPO, valor], …] (se pueden repetir) o una expresión
    que dé esa lista."""
    if isinstance(prog, str):
        prog = evalua(prog, env=env)
    pares = prog.items() if isinstance(prog, dict) else (prog or [])
    for k, v in pares:
        await pon(bus, k, evalua(v, env=env) if isinstance(v, str) else v)


async def ciclos(dut, n):
    for _ in range(n):
        await RisingEdge(getattr(dut, NOM["clk"]))


def fuera_del_mapa():
    usados = {r["desp"] for r in DOC["registros"]}
    libres = [x for x in range(0, DOC["tamano"], 4) if x not in usados]
    return libres[0] if libres else None


def esperado_lectura(r):
    """(valor, máscara de los bits que se comprueban) tras el reset; las constantes que son una expresión de
    parámetros, con los parámetros del banco."""
    v, m = 0, 0
    for c in r["campos"]:
        if c["acceso"] in ("ro", "w1c"):   # un w1c lo puede poner el núcleo nada más salir del reset
            continue
        m |= mascara(c)
        val = 0 if c["acceso"] == "pulso" else c["reset"]
        if c.get("expr"):
            val = ancho(c["expr"], val) & ((1 << (c["msb"] - c["lsb"] + 1)) - 1)
        v |= val << c["lsb"]
    return v, m


# ---------------------------------------------------------------- pruebas
@cocotb.test()
async def registros_reset(dut):
    """Cada registro tras el reset; fuera del mapa, error (o 0 en Avalon)."""
    bus, _ = await arranca(dut)
    for r in DOC["registros"]:
        v, ok = await bus.lee(r["desp"])
        e, m = esperado_lectura(r)
        assert ok, f"{r['nombre']}: respuesta de error"
        assert v & m == e, f"{r['nombre']}: 0x{v:08X} y se esperaba 0x{e:08X} (máscara 0x{m:08X})"
    if DOC.get("id"):
        assert (await bus.lee(0))[0] == int(DOC["id"], 16)
    x = fuera_del_mapa()
    if x is not None and NATIVO and not NATIVO.get("error"):
        if NATIVO.get("fuera_lee_cero"):
            assert (await bus.lee(x))[0] == 0, f"0x{x:02X}: fuera del mapa no se lee 0"
    elif x is not None:
        v, ok = await bus.lee(x)
        if VAR == "avalon" or (VAR == "wb" and not DOC.get("wb_err", True)):
            assert v == 0, f"fuera del mapa se lee 0x{v:X}"
        else:
            assert not ok, f"0x{x:02X}: fuera del mapa y sin error"


@cocotb.test()
async def registros_escritura(dut):
    """rw: valores al azar y escrituras de un byte; const: no cambia; fuera del mapa: error."""
    bus, _ = await arranca(dut)
    rng = random.Random(SEMILLA)
    for r in DOC["registros"]:
        rw = [c for c in r["campos"] if c["acceso"] == "rw"]
        if not rw:
            continue
        m = sum(mascara(c) for c in rw)
        actual = esperado_lectura(r)[0] & m
        for _ in range(6):
            dato = rng.randrange(1 << 32)
            strb = 0xF if rng.random() < 0.5 else 1 << rng.randrange(4)
            assert await bus.escribe(r["desp"], dato, strb)
            bytes_ = sum(0xFF << (8 * i) for i in range(4) if strb >> i & 1)
            actual = (actual & ~bytes_ | dato & bytes_) & m
            v, ok = await bus.lee(r["desp"])
            assert ok and v & m == actual, f"{r['nombre']}: 0x{v & m:08X} y se esperaba 0x{actual:08X}"
        e, _ = esperado_lectura(r)
        assert await bus.escribe(r["desp"], e)            # deja el reset
    for r in DOC["registros"]:
        if all(c["acceso"] == "const" for c in r["campos"]):
            e, _ = esperado_lectura(r)
            assert await bus.escribe(r["desp"], ~e & 0xFFFFFFFF)
            assert (await bus.lee(r["desp"]))[0] == e, f"{r['nombre']}: una constante ha cambiado"
    x = fuera_del_mapa()
    if x is not None and VAR != "avalon" and (not NATIVO or NATIVO.get("error")) and DOC.get("wb_err", True):
        assert not await bus.escribe(x, 0x1234), f"0x{x:02X}: escritura fuera del mapa sin error"


def _igual(rec, esp):
    """rec = (dato, tuser, tlast); esp = dato, o (dato, tuser[, tlast]) si el modelo da también esos campos."""
    if not isinstance(esp, (tuple, list)):
        return rec[0] == esp
    return all(e is None or r == e for r, e in zip(rec, esp))


async def lee_campo(dut, bus, nombre):
    """Valor de un campo: por dentro si la IP es generada (señal c_…), por el bus si el bus es nativo."""
    r, c = campo(nombre)
    if not NATIVO:
        return int(getattr(dut.ip, senal(nombre)).value)
    v, _ = await bus.lee(r["desp"])
    return (v & mascara(c)) >> c["lsb"]


def _prueba_secuencia(caso):
    async def prueba(dut):
        bus, motor = await arranca(dut)
        for paso in caso["pasos"]:
            if "escribe" in paso:
                await programa(bus, paso["escribe"])
            if "espera" in paso:
                await ciclos(dut, int(paso["espera"]))
            if "manda" in paso:
                for k, v in paso["manda"].items():
                    motor.manda(k, list(evalua(v) if isinstance(v, str) else v))
            for k, v in (paso.get("lee") or {}).items():
                r, c = campo(k) if "." in k else (REGS[k], None)
                got, ok = await bus.lee(r["desp"])
                if c is not None:
                    got = (got & mascara(c)) >> c["lsb"]
                esp = evalua(v) if isinstance(v, str) else v
                assert ok and got == esp, f"{k}: 0x{got:X} y se esperaba 0x{esp:X}"
    prueba.__name__ = prueba.__qualname__ = f"secuencia_{caso['nombre']}"
    prueba.__doc__ = f"Secuencia «{caso['nombre']}» de escrituras y lecturas por el bus contra el modelo."
    return prueba


def _prueba_flujo(caso):
    async def prueba(dut):
        bus, motor = await arranca(dut)
        env = {}
        crudas = {k: list(evalua(v, env=env)) for k, v in (caso.get("entradas") or {}).items()}
        entradas = {k: v for k, v in crudas.items() if "." not in k}
        for k, v in crudas.items():   # x.ultimo y x.usuario: listas del mismo largo que x
            if "." in k:
                base, _, campo_ = k.partition(".")
                pos = {"usuario": 1, "ultimo": 2}[campo_]
                entradas[base] = [tuple((w if isinstance(w, tuple) else (w, 0, 0))[:pos]) + (e,) +
                                  tuple((w if isinstance(w, tuple) else (w, 0, 0))[pos + 1:]) for w, e in zip(entradas[base], v)]
        env.update({k: [w[0] if isinstance(w, tuple) else w for w in v] for k, v in entradas.items()})
        conds = {k: list(evalua(v, env=env)) for k, v in (caso.get("conduits") or {}).items()}
        env.update(conds)
        salidas = {k: list(evalua(v, None, env)) for k, v in (caso.get("salidas") or {}).items()}
        await programa(bus, caso.get("programa"), env)
        if "tready" in caso:   # probabilidad de tready en los flujos de salida (1: sin contrapresión; un núcleo
            motor.q = float(caso["tready"])   # que no se puede parar, como un transmisor, no la admite)
        if "tvalid" in caso:
            motor.p = float(caso["tvalid"])
        mem = caso.get("memoria") or PRUEBA.get("memoria")
        if mem:
            motor.memoria = Memoria(dut, mem, evalua(mem["contenido"], env=env), random.Random(SEMILLA + 2))
        for k, v in conds.items():
            motor.conduits_ent[k] = list(v)
        for k, v in entradas.items():
            motor.manda(k, v)
        total = sum(len(v) for v in entradas.values()) + sum(len(v) for v in salidas.values()) + \
            sum(len(v) for v in conds.values())
        limite = motor.ciclo + int(caso.get("ciclos", 60 * total + 3000))
        while motor.ciclo < limite and motor.ocupado():
            await ciclos(dut, 1)
        await programa(bus, caso.get("despues"), env)
        while motor.ciclo < limite and any(len(motor.sumideros[k]["rec"]) < len(v) for k, v in salidas.items()):
            await ciclos(dut, 1)
        await ciclos(dut, 40)
        for k, v in salidas.items():
            x = motor.sumideros[k]
            rec = x["rec"][:len(v)] if caso.get("prefijo") else x["rec"]
            assert len(rec) == len(v), f"{k}: salen {len(rec)} palabras y el modelo da {len(v)}"
            malas = [i for i, (a, b) in enumerate(zip(rec, v)) if not _igual(a, b)]
            assert not malas, (f"{k}: {len(malas)} palabras distintas; la {malas[0]}: {rec[malas[0]]} != {v[malas[0]]}; "
                               f"salen {[w[0] for w in rec[:6]]}, el modelo da {v[:6]}")
            cada = x["f"].get("cada")
            if cada:   # tlast generado: en la palabra K-1, 2K-1…, con K evaluado con los parámetros del banco
                K = ancho(cada, x["f"].get("cada_num"))
                mal = [i for i, w in enumerate(rec) if w[2] != int((i + 1) % K == 0)]
                assert not mal, f"{k}: tlast mal en la palabra {mal[0]} (cada {K})"
        for k, v in (caso.get("lee") or {}).items():   # registros que dan el resultado, al acabar
            r, c = campo(k) if "." in k else (REGS[k], None)
            got, ok = await bus.lee(r["desp"])
            if c is not None:
                got = (got & mascara(c)) >> c["lsb"]
            esp = evalua(v, None, env) if isinstance(v, str) else v
            assert ok and got == esp, f"{k}: 0x{got:X} y se esperaba 0x{esp:X}"
    prueba.__name__ = prueba.__qualname__ = f"flujo_{caso['nombre']}"
    prueba.__doc__ = f"Flujo «{caso['nombre']}» contra el modelo, con huecos y contrapresión al azar."
    return prueba


def _prueba_conduit(caso):
    async def prueba(dut):
        assert not NATIVO, "prueba.conduit necesita una IP generada (mira la señal de arranque dentro)"
        bus, motor = await arranca(dut)
        await programa(bus, caso.get("programa"))
        n = int(caso["ciclos"])
        motor.arranca_captura(senal(caso["arranque"]), n)
        await pon(bus, caso["arranque"], 1)
        while motor.captura["estado"] != "fin":
            await ciclos(dut, 1)
        esp = evalua(caso["salidas"], {"programa": caso.get("programa") or {}, "ciclos": n})
        for k, v in esp.items():
            got = motor.captura["datos"][k]
            malas = [i for i, (a, b) in enumerate(zip(got, v)) if a != b]
            assert len(got) == len(v) == n, f"{k}: {len(got)} ciclos capturados, {len(v)} del modelo"
            assert not malas, f"{k}: {len(malas)} ciclos distintos; el {malas[0]}: {got[malas[0]]} != {v[malas[0]]}"
    prueba.__name__ = prueba.__qualname__ = f"conduit_{caso['nombre']}"
    prueba.__doc__ = f"Conduits «{caso['nombre']}» ciclo a ciclo contra el modelo."
    return prueba


def _prueba_irq(caso):
    async def prueba(dut):
        bus, motor = await arranca(dut)
        i = next(x for x in DOC["interrupciones"] if x["nombre"] == caso["nombre"])
        irq = getattr(dut, NOM["irq"](i["nombre"]))
        assert int(irq.value) == 0, "interrupción alta tras el reset"
        if i.get("habilita"):
            await pon(bus, i["habilita"], 0)
        pv = caso.get("provoca") or {}
        await programa(bus, pv.get("registros"))
        for k, v in (pv.get("flujo") or {}).items():
            motor.manda(k, list(evalua(v) if isinstance(v, str) else v))
        for k, v in (pv.get("conduits") or {}).items():   # una entrada de patilla, ciclo a ciclo
            motor.conduits_ent[k] = list(evalua(v) if isinstance(v, str) else v)
        n = int(caso.get("ciclos", 1000))
        if i.get("puerto"):   # la da el núcleo: sube sola; se borra con «borra»
            for _ in range(n):
                await ciclos(dut, 1)
                if int(irq.value):
                    break
            else:
                raise AssertionError(f"la interrupción no sube en {n} ciclos")
            await programa(bus, caso.get("para"))
            await programa(bus, caso.get("borra"))
            await ciclos(dut, 4)
            assert int(irq.value) == 0, "tras «borra», la interrupción sigue alta"
            return
        for _ in range(n):
            await ciclos(dut, 1)
            if i.get("habilita"):
                assert int(irq.value) == 0, "la interrupción sube sin estar habilitada"
            if any([await lee_campo(dut, bus, s_) for s_ in i["fuente"]]):
                break
        else:
            raise AssertionError(f"ninguna fuente ({', '.join(i['fuente'])}) sube en {n} ciclos")
        await programa(bus, caso.get("para"))
        await ciclos(dut, int(caso.get("espera", 0)))
        for s_ in i["fuente"]:
            r, c = campo(s_)
            v, _ = await bus.lee(r["desp"])
            if await lee_campo(dut, bus, s_):
                assert v & mascara(c), f"{s_}: a 1 dentro y se lee 0 por el bus"
        if i.get("habilita"):
            await pon(bus, i["habilita"], 1)
        await ciclos(dut, 2)
        assert int(irq.value) == 1, "habilitada y con la fuente a 1, la interrupción no sube"
        w1c = [campo(s_) for s_ in i["fuente"] if campo(s_)[1]["acceso"] == "w1c"]
        for r in {r["nombre"]: r for r, _ in w1c}.values():
            assert await bus.escribe(r["desp"], 0)                     # escribir 0 no borra
        await ciclos(dut, 2)
        assert int(irq.value) == 1, "escribir 0 en las fuentes ha borrado la interrupción"
        for r, c in w1c:
            assert await bus.escribe(r["desp"], mascara(c))
        await ciclos(dut, 3)
        assert int(irq.value) == 0, "borradas las fuentes, la interrupción sigue alta"
    prueba.__name__ = prueba.__qualname__ = f"interrupcion_{caso['nombre']}"
    prueba.__doc__ = f"Interrupción «{caso['nombre']}»: habilitación, fuente y borrado por el bus."
    return prueba


for _c in PRUEBA.get("flujo") or []:
    globals()[f"flujo_{_c['nombre']}"] = cocotb.test()(_prueba_flujo(_c))
for _c in PRUEBA.get("conduit") or []:
    globals()[f"conduit_{_c['nombre']}"] = cocotb.test()(_prueba_conduit(_c))
for _c in PRUEBA.get("interrupcion") or []:
    globals()[f"interrupcion_{_c['nombre']}"] = cocotb.test()(_prueba_irq(_c))
for _c in PRUEBA.get("secuencia") or []:
    globals()[f"secuencia_{_c['nombre']}"] = cocotb.test()(_prueba_secuencia(_c))
