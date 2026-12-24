"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

19b-soc-picorv32: «SoC PicoRV32 con acelerador» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.soc = m = SocIP(self.platform)
    self.bus.add_slave("soc", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class SocIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.source_salida = stream.Endpoint([("data", 32)])
        self.irq = Signal()
        con = dict(
            i_clk=ClockSignal(cd), i_rst=ResetSignal(cd),
            i_wb_cyc_i=b.cyc,
            i_wb_stb_i=b.stb,
            i_wb_we_i=b.we,
            i_wb_adr_i=b.adr[:2],
            i_wb_sel_i=b.sel,
            i_wb_dat_i=b.dat_w,
            o_wb_dat_o=b.dat_r,
            o_wb_ack_o=b.ack,
            o_wb_err_o=b.err,
            o_source_salida_valid=self.source_salida.valid, i_source_salida_ready=self.source_salida.ready, o_source_salida_data=self.source_salida.data,
            o_irq=self.irq,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("soc_wb", **con)
        for f in ("ip/rtl/soc_ip.v", "ip/rtl/soc_wb.v", "ip/rtl/soc_fifo.v", "rtl/soc.v", "../19a-acelerador-wb/rtl/acelerador_wb.v", "../../terceros/picorv32/picorv32.v"):
            platform.add_source(str(AQUI.parent / f))
