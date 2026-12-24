"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

02b-ram: «RAM de doble puerto de 1024 × 16 bits» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.ram_dp = m = RamDpIP(self.platform)
    self.bus.add_slave("ram_dp", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class RamDpIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_esc = stream.Endpoint([("data", 32)])
        self.sink_dir = stream.Endpoint([("data", 16)])
        self.source_dato = stream.Endpoint([("data", 16)])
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
            i_sink_esc_valid=self.sink_esc.valid, o_sink_esc_ready=self.sink_esc.ready, i_sink_esc_data=self.sink_esc.data,
            i_sink_dir_valid=self.sink_dir.valid, o_sink_dir_ready=self.sink_dir.ready, i_sink_dir_data=self.sink_dir.data,
            o_source_dato_valid=self.source_dato.valid, i_source_dato_ready=self.source_dato.ready, o_source_dato_data=self.source_dato.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("ram_dp_wb", **con)
        for f in ("ip/rtl/ram_dp_ip.v", "ip/rtl/ram_dp_wb.v", "ip/rtl/ram_dp_fifo.v", "rtl/ram.v"):
            platform.add_source(str(AQUI.parent / f))
