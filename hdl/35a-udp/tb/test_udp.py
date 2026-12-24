"""Banco cocotb de 35a-udp: cada byte de la trama contra el modelo y contra una referencia independiente.

La referencia es scapy (Ether/IP/UDP) si está instalado, y siempre struct + zlib.crc32 con una suma de
comprobación calculada de otra forma (módulo 2¹⁶ − 1). El banco también guarda la primera trama en un .pcap
que abre Wireshark, y la disección de scapy, en evidencia/.
"""
import os
import random
import struct
import sys
import zlib
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ReadOnly, RisingEdge

import modelo as M

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "herramientas"))
from traza import Traza  # noqa: E402

try:
    from scapy.all import IP, UDP, Ether, Raw  # noqa: E402
    SCAPY = True
except ImportError:
    SCAPY = False


def ref_struct(carga: bytes, ident: int) -> bytes:
    """Trama sin el modelo: struct para los campos, suma módulo 0xFFFF y zlib.crc32 para el FCS."""
    eth = struct.pack("!6s6sH", M.MAC_DST.to_bytes(6, "big"), M.MAC_SRC.to_bytes(6, "big"), 0x0800)
    ip0 = struct.pack("!BBHHHBBHII", 0x45, 0, 28 + len(carga), ident, 0x4000, M.TTL, 17, 0, M.IP_SRC, M.IP_DST)
    s = sum(struct.unpack("!10H", ip0)) % 0xFFFF          # 2¹⁶ ≡ 1 (mód 2¹⁶ − 1)
    ip = ip0[:10] + struct.pack("!H", 0xFFFF - s) + ip0[12:]
    udp = struct.pack("!HHHH", M.PUERTO_SRC, M.PUERTO_DST, 8 + len(carga), 0)
    cuerpo = eth + ip + udp + carga
    return M.PREAMBULO + cuerpo + struct.pack("<I", zlib.crc32(cuerpo))


def ref_scapy(carga: bytes, ident: int):
    def mac(v):
        return ":".join(f"{b:02x}" for b in v.to_bytes(6, "big"))

    def ip(v):
        return ".".join(str(b) for b in v.to_bytes(4, "big"))
    p = (Ether(dst=mac(M.MAC_DST), src=mac(M.MAC_SRC)) /
         IP(src=ip(M.IP_SRC), dst=ip(M.IP_DST), id=ident, flags="DF", ttl=M.TTL) /
         UDP(sport=M.PUERTO_SRC, dport=M.PUERTO_DST, chksum=0) / Raw(carga))
    cuerpo = bytes(p)
    return M.PREAMBULO + cuerpo + struct.pack("<I", zlib.crc32(cuerpo)), p


async def arranca(dut):
    cocotb.start_soon(Clock(dut.clk, 8, unit="ns").start())   # 125 MHz
    dut.rst.value = 1
    dut.escribe.value = 0
    dut.envia.value = 0
    dut.dir.value = 0
    dut.dato.value = 0
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst.value = 0


async def escribe(dut, carga):
    for k, b in enumerate(carga):
        dut.escribe.value = 1
        dut.dir.value = k
        dut.dato.value = b
        await RisingEdge(dut.clk)
    dut.escribe.value = 0


async def recoge(dut, n_tramas=1, maximo=4000):
    """Bytes de cada trama (mientras tx_en = 1) y huecos entre tramas, en ciclos."""
    tramas, huecos, actual, hueco = [], [], [], 0
    for _ in range(maximo):
        await RisingEdge(dut.clk)
        await ReadOnly()
        if int(dut.tx_en.value):
            if not actual and tramas:
                huecos.append(hueco)
            actual.append(int(dut.txd.value))
        else:
            if actual:
                tramas.append(bytes(actual))
                actual, hueco = [], 0
                if len(tramas) == n_tramas:
                    break
            hueco += 1
    return tramas, huecos


async def pulso(dut):
    dut.envia.value = 1
    await RisingEdge(dut.clk)
    dut.envia.value = 0


def comprueba(t, carga, ident):
    m = M.trama(carga, ident)
    assert t == m, f"trama {ident}: distinta del modelo\n{t.hex()}\n{m.hex()}"
    assert t == ref_struct(carga, ident), f"trama {ident}: distinta de struct + zlib"
    if SCAPY:
        assert t == ref_scapy(carga, ident)[0], f"trama {ident}: distinta de scapy"
    assert M.crc32(t[8:]) == M.RESIDUO, "el residuo del CRC no es la constante"


@cocotb.test()
async def dirigida(dut):
    """Carga 0, 1, 2…; la trama se compara y se guarda para Wireshark."""
    await arranca(dut)
    carga = bytes(range(M.LONG))
    await escribe(dut, carga)
    rec = cocotb.start_soon(recoge(dut))
    await pulso(dut)
    (t,), _ = await rec
    comprueba(t, carga, 0)
    if SCAPY and os.environ.get("BANCO_SIM", "icarus") == "icarus":
        from scapy.utils import wrpcap
        ev = REPO / "evidencia"
        p = ref_scapy(carga, 0)[1]
        wrpcap(str(ev / "35a-udp-trama.pcap"), [p])
        texto = "\n".join(ln if "load" not in ln else ln[:ln.index("=") + 2] + repr(carga[:12])[:-1] + "…'"
                          for ln in p.show2(dump=True).splitlines()) + "\n"
        (ev / "35a-udp-scapy.txt").write_text(texto, encoding="utf-8")
    await RisingEdge(dut.clk)


@cocotb.test()
async def seguidas(dut):
    """«envia» fijo a 1: tres tramas con la identificación 0, 1 y 2 y 12 bytes de hueco exactos."""
    await arranca(dut)
    carga = bytes((7 * k) & 0xFF for k in range(M.LONG))
    await escribe(dut, carga)
    dut.envia.value = 1
    tramas, huecos = await recoge(dut, 3)
    await RisingEdge(dut.clk)
    dut.envia.value = 0
    for i, t in enumerate(tramas):
        comprueba(t, carga, i)
    assert huecos == [M.HUECO, M.HUECO], f"huecos {huecos}"
    await RisingEdge(dut.clk)


@cocotb.test()
async def ocupado_ignora(dut):
    """Un «envia» durante una trama no corta ni duplica nada."""
    await arranca(dut)
    carga = bytes(range(100, 100 + M.LONG))
    await escribe(dut, carga)
    rec = cocotb.start_soon(recoge(dut, 1))
    await pulso(dut)
    for _ in range(40):
        await RisingEdge(dut.clk)
    await pulso(dut)
    (t,), _ = await rec
    comprueba(t, carga, 0)
    for _ in range(30):
        await RisingEdge(dut.clk)
    t2, _ = await recoge(dut, 1, maximo=200)
    assert t2 == [], "el segundo «envia» no se debía atender"


@cocotb.test()
async def aleatoria(dut):
    """Quince tramas con carga y esperas al azar (semilla 30)."""
    rng = random.Random(30)
    await arranca(dut)
    for ident in range(15):
        carga = bytes(rng.randrange(256) for _ in range(M.LONG))
        await escribe(dut, carga)
        for _ in range(rng.randrange(0, 20)):
            await RisingEdge(dut.clk)
        rec = cocotb.start_soon(recoge(dut))
        await pulso(dut)
        (t,), _ = await rec
        comprueba(t, carga, ident)
        while int(dut.ocupado.value):
            await RisingEdge(dut.clk)


@cocotb.test()
async def traza(dut):
    """Traza de una trama entera para los diagramas de tiempos."""
    await arranca(dut)
    await escribe(dut, bytes(range(M.LONG)))
    t = Traza(dut, ["envia", "ocupado", "pos", "tipo", "txd", "tx_en"], "35a-udp-trama")
    captura = cocotb.start_soon(t.captura(150))
    await RisingEdge(dut.clk)
    await pulso(dut)
    await captura
    t.guarda()
