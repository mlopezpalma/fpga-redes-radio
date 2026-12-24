"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

38b-pid: «PID en coma fija con antiwindup» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.pid = m = PidIP(self.platform)
    self.bus.add_slave("pid", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class PidIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_med = stream.Endpoint([("data", 16)])
        self.source_u = stream.Endpoint([("data", 16)])
        con = dict(
            i_clk=ClockSignal(cd), i_rst=ResetSignal(cd),
            i_wb_cyc_i=b.cyc,
            i_wb_stb_i=b.stb,
            i_wb_we_i=b.we,
            i_wb_adr_i=b.adr[:3],
            i_wb_sel_i=b.sel,
            i_wb_dat_i=b.dat_w,
            o_wb_dat_o=b.dat_r,
            o_wb_ack_o=b.ack,
            o_wb_err_o=b.err,
            i_sink_med_valid=self.sink_med.valid, o_sink_med_ready=self.sink_med.ready, i_sink_med_data=self.sink_med.data,
            o_source_u_valid=self.source_u.valid, i_source_u_ready=self.source_u.ready, o_source_u_data=self.source_u.data,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("pid_wb", **con)
        for f in ("ip/rtl/pid_ip.v", "ip/rtl/pid_wb.v", "ip/rtl/pid_fifo.v", "rtl/pid.v"):
            platform.add_source(str(AQUI.parent / f))
