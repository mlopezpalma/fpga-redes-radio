"""Banco cocotb de dos nodos CAN con el bus como AND cableado: bits del bus contra modelo.py, arbitraje,
pruebas al azar, errores forzados y barrido de la diferencia entre los relojes de los dos nodos."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge
import modelo as M

HERR = Path(__file__).resolve().parents[3] / "herramientas"
sys.path.insert(0, str(HERR))
from traza import Traza  # noqa: E402

PER = 20000          # ps: 50 MHz; BRP = 2 y 10 tq por bit → 20 ciclos por bit
BIT = 20


def v(s):
    x = s.value
    return int(x) if x.is_resolvable else 0


def empaqueta(datos):
    """Bytes → tx_datos de 64 bits, el byte 0 en [63:56]."""
    w = 0
    for k, d in enumerate(datos[:8]):
        w |= d << (56 - 8 * k)
    return w


class Banco:
    def __init__(self, dut):
        self.dut = dut
        self.reloj_a = Clock(dut.clk_a, PER, unit="ps")
        self.reloj_a.start()
        self.reloj_b = None
        self.pon_reloj_b(0.0)
        self.bus, self.ev = [], []
        cocotb.start_soon(self._mira("a", dut.clk_a))
        cocotb.start_soon(self._mira("b", dut.clk_b))

    def pon_reloj_b(self, delta):
        if self.reloj_b:
            self.reloj_b.stop()
        self.reloj_b = Clock(self.dut.clk_b, round(PER * (1 + delta)), unit="ps")
        self.reloj_b.start()

    async def reinicia(self):
        d = self.dut
        d.rst.value, d.ext.value, d.a_pet.value, d.b_pet.value = 1, 1, 0, 0
        await ClockCycles(d.clk_a, 6)
        d.rst.value = 0
        await ClockCycles(d.clk_a, 13 * BIT)      # 11 bits recesivos: bus libre
        self.bus.clear()
        self.ev.clear()

    async def _mira(self, nodo, clk):
        d = self.dut
        while True:
            await RisingEdge(clk)
            if nodo == "a" and v(d.a_pm):
                self.bus.append(v(d.bus))
            for e in ("hecho", "perdido", "err"):
                if v(getattr(d, f"{nodo}_{e}")):
                    self.ev.append((nodo, e))
            if v(getattr(d, f"{nodo}_val")):
                n = v(getattr(d, f"{nodo}_rdlc"))
                w = v(getattr(d, f"{nodo}_rdatos"))
                datos = [(w >> (56 - 8 * k)) & 0xFF for k in range(min(n, 8))]
                self.ev.append((nodo, "rx", v(getattr(d, f"{nodo}_rid")), n, datos))

    async def pide(self, nodo, ident, dlc, datos):
        d = self.dut
        clk = d.clk_a if nodo == "a" else d.clk_b
        await FallingEdge(clk)          # lejos del flanco que muestrea
        getattr(d, f"{nodo}_id").value = ident
        getattr(d, f"{nodo}_dlc").value = dlc
        getattr(d, f"{nodo}_datos").value = empaqueta(datos)
        getattr(d, f"{nodo}_pet").value = 1
        await RisingEdge(clk)
        getattr(d, f"{nodo}_pet").value = 0

    async def espera_libre(self, max_bits=600):
        """Espera a que no quede nada pendiente y pasen 4 bits de bus libre."""
        d = self.dut
        for _ in range(max_bits):
            await ClockCycles(d.clk_a, BIT)
            if not v(d.a_pend) and not v(d.b_pend):
                break
        await ClockCycles(d.clk_a, 4 * BIT)

    def recibidas(self, nodo):
        return [e[2:] for e in self.ev if e[0] == nodo and e[1] == "rx"]

    def bus_trama(self):
        """Bits del bus desde el primer dominante (SOF)."""
        i = self.bus.index(0)
        return self.bus[i:]


def igual(hw, ref):
    """Compara bits del bus con el modelo; si difieren, dice dónde."""
    hw = hw[:len(ref)]
    if hw != ref:
        i = next((k for k, (x, y) in enumerate(zip(hw, ref)) if x != y), min(len(hw), len(ref)))
        raise AssertionError(f"bit {i}: hw {hw[max(0, i - 8):i + 8]} modelo {ref[max(0, i - 8):i + 8]}"
                             f" (hw {len(hw)} bits, modelo {len(ref)})")


@cocotb.test()
async def trama(dut):
    """A envía 0x123 con dos bytes: cada bit del bus (en el punto de muestreo de A) igual que el modelo, y B
    la recibe y la reconoce."""
    b = Banco(dut)
    await b.reinicia()
    await b.pide("a", 0x123, 2, [0xAB, 0xCD])
    await b.espera_libre()
    ref = M.trama(0x123, 2, [0xAB, 0xCD])
    igual(b.bus_trama(), ref)
    assert b.recibidas("b") == [(0x123, 2, [0xAB, 0xCD])]
    assert ("a", "hecho") in b.ev and not any(e[1] == "err" for e in b.ev)


@cocotb.test()
async def arbitraje(dut):
    """A (0x65) y B (0x64) piden a la vez: B gana en el último bit del identificador, A lo nota, se retira y
    reintenta tras la pausa. El bus es el del modelo bit a bit. Deja la traza del diagrama."""
    b = Banco(dut)
    await b.reinicia()
    t = Traza(dut, ["bus", "a_tx", "b_tx", "a_pm", "a_perdido", "b_hecho"], "23b-can-arbitraje",
              reloj="clk_a")
    cap = cocotb.start_soon(t.captura(17 * BIT))
    cocotb.start_soon(b.pide("b", 0x64, 1, [0x5A]))
    await b.pide("a", 0x65, 1, [0xA5])
    await cap
    t.guarda()
    await b.espera_libre()
    orden, ref = M.arbitraje([(0x65, 1, [0xA5]), (0x64, 1, [0x5A])])
    igual(b.bus_trama(), ref)
    assert ("a", "perdido") in b.ev and ("a", "hecho") in b.ev and ("b", "hecho") in b.ev
    assert b.recibidas("a") == [(0x64, 1, [0x5A])] and b.recibidas("b") == [(0x65, 1, [0xA5])]


@cocotb.test()
async def aleatoria(dut):
    """40 rondas al azar (semilla 22): uno o los dos nodos piden a la vez, identificadores distintos, DLC de
    0 a 8 y datos al azar. Cada trama llega una vez al otro nodo, en el orden del arbitraje y bit a bit."""
    b = Banco(dut)
    await b.reinicia()
    rng = random.Random(22)
    for _ in range(40):
        quien = rng.choice(["a", "b", "ab"])
        ids = rng.sample(range(2048), 2)
        pet = {}
        for k, nodo in enumerate("ab"):
            if nodo in quien:
                dlc = rng.randint(0, 8)
                pet[nodo] = (ids[k], dlc, [rng.randrange(256) for _ in range(dlc)])
        b.bus.clear()
        b.ev.clear()
        await ClockCycles(dut.clk_a, rng.randrange(BIT))
        for nodo, p in pet.items():
            cocotb.start_soon(b.pide(nodo, *p))
        await RisingEdge(dut.clk_a)
        await b.espera_libre()
        orden, ref = M.arbitraje(list(pet.values()))
        igual(b.bus_trama(), ref)
        for nodo, p in pet.items():
            otro = "b" if nodo == "a" else "a"
            assert b.recibidas(otro) == [p], (nodo, p, b.ev)
            assert (nodo, "hecho") in b.ev
        assert not any(e[1] == "err" for e in b.ev), b.ev


@cocotb.test()
async def errores(dut):
    """El banco fuerza un bit dominante en los datos de una trama de A: A ve un error de bit y B uno de
    relleno, forma o CRC; nadie da la trama por buena, A la repite y B la recibe una sola vez."""
    b = Banco(dut)
    await b.reinicia()
    rng = random.Random(5)
    for k in range(6):
        b.ev.clear()
        datos = [0xFF, 0xFF, rng.randrange(256), 0xFF]
        await b.pide("a", 0x2A0 + k, 4, datos)
        await ClockCycles(dut.clk_a, (22 + 2 * k) * BIT)     # en los dos 0xFF
        dut.ext.value = 0                                  # dos bits: uno es recesivo
        await ClockCycles(dut.clk_a, 2 * BIT)
        dut.ext.value = 1
        await b.espera_libre()
        assert ("a", "err") in b.ev and ("b", "err") in b.ev, b.ev
        assert b.recibidas("b") == [(0x2A0 + k, 4, datos)]
        assert ("a", "hecho") in b.ev


@cocotb.test()
async def tolerancia(dut):
    """Barrido de la diferencia Δ entre los relojes de B y de A, de −4 % a +4 %, con datos que separan hasta 8
    bits los flancos de resincronización (0xF0): A → B y B → A. Se guarda qué Δ pasan."""
    b = Banco(dut)
    filas = []
    for i in range(-16, 17):
        delta = i * 0.0025
        b.pon_reloj_b(delta)
        await b.reinicia()
        ok = True
        for nodo, otro in (("a", "b"), ("b", "a")):
            b.ev.clear()
            p = (0x0F0, 8, [0xF0] * 8)
            await b.pide(nodo, *p)
            await b.espera_libre(max_bits=400)
            ok = ok and b.recibidas(otro) == [p] and (nodo, "hecho") in b.ev \
                and not any(e[1] == "err" for e in b.ev)
        filas.append([round(delta, 4), ok])
    b.pon_reloj_b(0.0)
    ps1, ps2, sjw, nbt = 3, 3, 2, 10
    lim = 2 * M.tolerancia(ps1, ps2, sjw, nbt)[1]   # dos nodos con ±df: Δ = 2·df
    for delta, ok in filas:
        if abs(delta) < lim - 1e-9:
            assert ok, delta
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        ruta = HERR.parent / "evidencia" / "trazas" / "23b-can-tolerancia.json"
        ruta.parent.mkdir(parents=True, exist_ok=True)
        ruta.write_text(json.dumps({"PS1": ps1, "PS2": ps2, "SJW": sjw, "NBT": nbt, "filas": filas}) + "\n",
                        encoding="utf-8")
