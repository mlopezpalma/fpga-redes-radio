"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

54a-motor-red: «Motor de red densa programable» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.motor = m = MotorIP(self.platform)
    self.bus.add_slave("motor", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class MotorIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_img = stream.Endpoint([("data", 64)])
        self.source_c = stream.Endpoint([("data", 40)])
        self.irq = Signal()
        self.mem_pide = Signal(1)
        self.mem_dir = Signal(20)
        self.mem_lon = Signal(8)
        self.mem_acepta = Signal(1)
        self.mem_val = Signal(1)
        self.mem_dato = Signal(64)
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
            i_sink_img_valid=self.sink_img.valid, o_sink_img_ready=self.sink_img.ready, i_sink_img_data=self.sink_img.data,
            o_source_c_valid=self.source_c.valid, i_source_c_ready=self.source_c.ready, o_source_c_data=self.source_c.data,
            o_irq=self.irq,
            o_mem_pide=self.mem_pide,
            o_mem_dir=self.mem_dir,
            o_mem_lon=self.mem_lon,
            i_mem_acepta=self.mem_acepta,
            i_mem_val=self.mem_val,
            i_mem_dato=self.mem_dato,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("motor_wb", **con)
        for f in ("ip/rtl/motor_ip.v", "ip/rtl/motor_wb.v", "ip/rtl/motor_fifo.v", "rtl/motor.v"):
            platform.add_source(str(AQUI.parent / f))
