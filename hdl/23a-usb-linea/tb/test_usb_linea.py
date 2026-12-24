"""Banco cocotb de la línea USB FS: el emisor bit a bit contra modelo.py, el receptor con paquetes del modelo
a una velocidad desviada ε y una fase al azar, el lazo emisor → receptor y el barrido de tolerancia."""
import json
import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, RisingEdge, Timer
import modelo as M

HERR = Path(__file__).resolve().parents[3] / "herramientas"
sys.path.insert(0, str(HERR))
from traza import Traza  # noqa: E402

PER = 20834                      # ps: 48 MHz
ESTADO = {(1, 0): M.J, (0, 1): M.K, (0, 0): M.SE0}


def v(senal):
    """Valor entero de una señal; 0 si aún es X (antes del reset)."""
    x = senal.value
    return int(x) if x.is_resolvable else 0


class Banco:
    def __init__(self, dut):
        self.dut, self.linea, self.rx, self.actual, self.lazo = dut, [], [], [], False
        cocotb.start_soon(Clock(dut.clk, PER, unit="ps").start())
        cocotb.start_soon(self._mira())

    async def reinicia(self):
        d = self.dut
        d.rst.value, d.tx_val.value, d.tx_dato.value = 1, 0, 0
        d.tx_ultimo.value, d.tx_crc16.value = 0, 0
        d.dp_i.value, d.dn_i.value = 1, 0
        await ClockCycles(d.clk, 4)
        d.rst.value = 0
        self.linea.clear()
        self.rx.clear()
        self.actual = []

    async def _mira(self):
        d = self.dut
        while True:
            await RisingEdge(d.clk)
            if v(d.oe):
                self.linea.append(ESTADO[(v(d.dp_o), v(d.dn_o))])
            if self.lazo:   # cable de la FPGA a sí misma: lo que sale entra
                o = v(d.oe)
                d.dp_i.value = v(d.dp_o) if o else 1
                d.dn_i.value = v(d.dn_o) if o else 0
            if v(d.rx_val):
                self.actual.append(v(d.rx_dato))
            if v(d.rx_fin):
                self.rx.append({"bytes": self.actual, "error": bool(v(d.rx_err)),
                                "crc16_ok": bool(v(d.rx_crc16_ok)),
                                "crc5_ok": bool(v(d.rx_crc5_ok))})
                self.actual = []

    async def envia(self, datos, crc=False):
        """Entrega los bytes al emisor, uno por pulso de tx_listo, y espera a que suelte la línea."""
        d = self.dut
        n0 = len(self.linea)
        for k, b in enumerate(datos):
            d.tx_val.value, d.tx_dato.value = 1, b
            d.tx_ultimo.value, d.tx_crc16.value = int(k == len(datos) - 1), int(crc)
            while True:
                await RisingEdge(d.clk)
                if v(d.tx_listo):
                    break
        d.tx_val.value = 0
        while not v(d.oe):
            await RisingEdge(d.clk)
        while v(d.oe):
            await RisingEdge(d.clk)
        await ClockCycles(d.clk, 2)
        return self.linea[n0::4]          # un estado por bit: el primer ciclo de cada bit

    async def conduce(self, estados, eps=0.0, fase=0.0):
        """Pone en D+ y D− los estados del modelo, con bits de 4·PER·(1 + eps) ps; fase en ps."""
        d = self.dut
        await Timer(int(fase) + 1, unit="ps")
        t, hecho = 0.0, 0
        for e in estados:
            d.dp_i.value, d.dn_i.value = M.NIVELES[e]
            t += 4 * PER * (1 + eps)
            paso = round(t) - hecho
            hecho += paso
            await Timer(paso, unit="ps")
        d.dp_i.value, d.dn_i.value = 1, 0
        await ClockCycles(d.clk, 8)


def compara(hw, ref):
    assert hw["error"] == ref["error"], (hw, ref)
    if not ref["error"]:
        assert hw["bytes"] == ref["bytes"], (hw, ref)
        assert hw["crc16_ok"] == ref["crc16_ok"] and hw["crc5_ok"] == ref["crc5_ok"], (hw, ref)


@cocotb.test()
async def control(dut):
    """CRC16 de «123456789» = 0xB4C8 (CRC-16/USB) detrás de un DATA0; SETUP a 0:0 con su CRC5."""
    b = Banco(dut)
    await b.reinicia()
    datos = [M.PID["DATA0"], *b"123456789"]
    linea = await b.envia(datos, crc=True)
    assert linea == M.paquete(datos, crc16_detras=True)
    assert M.recibe(linea)[0]["bytes"][-2:] == [0xC8, 0xB4]
    for pq in (M.ficha("SETUP", 0, 0), M.ficha("IN", 0x15, 0xE), M.datos_con_crc("DATA1", [])):
        await b.conduce([M.J] * 4 + M.paquete(pq) + [M.J] * 4)
        ref = M.recibe(M.paquete(pq))[0]
        compara(b.rx[-1], ref)
    assert b.rx[0]["crc5_ok"] and b.rx[1]["crc5_ok"] and b.rx[2]["crc16_ok"]


@cocotb.test()
async def emisor_aleatorio(dut):
    """60 paquetes al azar (semilla 22), con muchos 0xFF para forzar el relleno: cada bit de la línea igual
    que el modelo."""
    b = Banco(dut)
    await b.reinicia()
    rng = random.Random(22)
    for _ in range(60):
        n = rng.randint(1, 24)
        datos = [0xFF if rng.random() < 0.4 else rng.randrange(256) for _ in range(n)]
        crc = rng.random() < 0.5
        linea = await b.envia(datos, crc)
        assert linea == M.paquete(datos, crc), datos


def paquete_al_azar(rng):
    tipo = rng.random()
    if tipo < 0.3:
        pq = M.ficha(rng.choice(["OUT", "IN", "SETUP", "SOF"]), rng.randrange(128), rng.randrange(16))
    elif tipo < 0.4:
        pq = [rng.choice([M.PID["ACK"], M.PID["NAK"], M.PID["STALL"]])]
    else:
        carga = [0xFF if rng.random() < 0.3 else rng.randrange(256) for _ in range(rng.randint(0, 32))]
        pq = M.datos_con_crc(rng.choice(["DATA0", "DATA1"]), carga)
    est = M.paquete(pq)
    golpe = rng.random()
    if golpe < 0.15:                          # un bit cambiado: el CRC lo delata
        i = rng.randrange(8, len(est) - 3)
        est[i] = M.K if est[i] == M.J else M.J
    elif golpe < 0.25:                        # siete unos seguidos: relleno roto
        est = est[:-3] + [est[-4]] * 7 + est[-3:]
    return est


@cocotb.test()
async def receptor_aleatorio(dut):
    """120 paquetes del modelo (fichas, apretones y datos), con ε al azar en ±0,25 % (la norma) y en ±2 %,
    fase al azar, bits cambiados y rellenos rotos: bytes, CRC y error iguales que el modelo."""
    b = Banco(dut)
    await b.reinicia()
    rng = random.Random(22)
    for k in range(120):
        est = paquete_al_azar(rng)
        eps = rng.uniform(-0.0025, 0.0025) if k % 2 else rng.uniform(-0.02, 0.02)
        n0 = len(b.rx)
        await b.conduce([M.J] * 3 + est + [M.J] * 3, eps, rng.uniform(0, 4 * PER))
        ref = M.recibe([M.J] * 3 + est + [M.J] * 3)
        assert len(b.rx) == n0 + 1 and len(ref) == 1
        compara(b.rx[-1], ref[0])


@cocotb.test()
async def lazo(dut):
    """El emisor conectado al receptor: ficha OUT, DATA0 con CRC y ACK; deja la traza del diagrama."""
    b = Banco(dut)
    await b.reinicia()
    b.lazo = True
    t = Traza(dut, ["oe", "dp_o", "dn_o", "tx_listo", "rx_activo", "rx_val", "rx_dato", "rx_fin",
                    "rx_crc16_ok"], "23a-usb-lazo")
    cap = cocotb.start_soon(t.captura(260))
    pqs = [(M.ficha("OUT", 3, 1), False), ([M.PID["DATA0"], 0xA5, 0xFF], True), ([M.PID["ACK"]], False)]
    for datos, crc in pqs:
        await b.envia(datos, crc)
        await ClockCycles(dut.clk, 6)
    await cap
    t.guarda()
    assert [p["bytes"] for p in b.rx] == [pqs[0][0], M.datos_con_crc("DATA0", [0xA5, 0xFF]), [M.PID["ACK"]]]
    assert b.rx[0]["crc5_ok"] and b.rx[1]["crc16_ok"] and not any(p["error"] for p in b.rx)


@cocotb.test()
async def tolerancia(dut):
    """Barrido de ε de −6 % a +11 % con 8 fases: paquete con relleno (0xFF) y con datos al azar. Debe pasar
    entero dentro de la cota de modelo.tolerancia(), y se guarda dónde falla."""
    b = Banco(dut)
    await b.reinicia()
    rng = random.Random(7)
    pq = M.datos_con_crc("DATA0", [0xFF] * 6 + [rng.randrange(256) for _ in range(6)])
    est = [M.J] * 3 + M.paquete(pq) + [M.J] * 3
    ref = M.recibe(est)[0]
    filas = []
    for i in range(-24, 45):
        eps = i * 0.0025
        for f in range(8):
            n0 = len(b.rx)
            await b.conduce(est, eps, (f + 0.5) * PER / 8)
            ok = len(b.rx) == n0 + 1 and not b.rx[-1]["error"] and b.rx[-1]["bytes"] == ref["bytes"] \
                and b.rx[-1]["crc16_ok"]
            filas.append([round(eps, 4), f, ok])
            await b.reinicia()
    pos, neg = M.tolerancia()
    for eps, f, ok in filas:
        if -neg < eps < pos:
            assert ok, (eps, f)
    if os.environ.get("BANCO_SIM", "icarus") == "icarus":
        ruta = HERR.parent / "evidencia" / "trazas" / "23a-usb-tolerancia.json"
        ruta.parent.mkdir(parents=True, exist_ok=True)
        ruta.write_text(json.dumps({"N": 4, "S": 2, "filas": filas}) + "\n", encoding="utf-8")
