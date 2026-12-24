"""GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.

24a-sdram: «Controlador de SDRAM SDR de 32 bits» como módulo de LiteX: Wishbone (self.bus), flujos
stream.Endpoint (sink_<nombre> entra, source_<nombre> sale), interrupciones y conduits como Signal.
Descrito, no construido: LiteX no está instalado en este equipo. Uso en un SoC de LiteX:
    self.submodules.sdram = m = SdramIP(self.platform)
    self.bus.add_slave("sdram", m.bus, SoCRegion(size=0x1000, cached=False))
"""
from pathlib import Path

from migen import ClockSignal, Instance, Module, ResetSignal, Signal
from litex.soc.interconnect import stream, wishbone

AQUI = Path(__file__).resolve().parents[1]


class SdramIP(Module):
    def __init__(self, platform, cd="sys", dominios=None, **parametros):
        dominios = dominios or {}   # dominio de reloj de la IP → dominio de LiteX
        self.bus = b = wishbone.Interface(data_width=32)
        self.sink_pet = stream.Endpoint([("data", 64)])
        self.source_lec = stream.Endpoint([("data", 32)])
        self.irq = Signal()
        self.sd_cs_n = Signal(1)
        self.sd_ras_n = Signal(1)
        self.sd_cas_n = Signal(1)
        self.sd_we_n = Signal(1)
        self.sd_ba = Signal(2)
        self.sd_a = Signal(11)
        self.sd_dqm = Signal(4)
        self.sd_dq_o = Signal(32)
        self.sd_dq_oe = Signal(1)
        self.sd_dq_i = Signal(32)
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
            i_sink_pet_valid=self.sink_pet.valid, o_sink_pet_ready=self.sink_pet.ready, i_sink_pet_data=self.sink_pet.data,
            o_source_lec_valid=self.source_lec.valid, i_source_lec_ready=self.source_lec.ready, o_source_lec_data=self.source_lec.data,
            o_irq=self.irq,
            o_sd_cs_n=self.sd_cs_n,
            o_sd_ras_n=self.sd_ras_n,
            o_sd_cas_n=self.sd_cas_n,
            o_sd_we_n=self.sd_we_n,
            o_sd_ba=self.sd_ba,
            o_sd_a=self.sd_a,
            o_sd_dqm=self.sd_dqm,
            o_sd_dq_o=self.sd_dq_o,
            o_sd_dq_oe=self.sd_dq_oe,
            i_sd_dq_i=self.sd_dq_i,
        )
        con.update({f"p_{k}": v for k, v in parametros.items()})
        self.specials += Instance("sdram_wb", **con)
        for f in ("ip/rtl/sdram_ip.v", "ip/rtl/sdram_wb.v", "ip/rtl/sdram_fifo.v", "rtl/sdram_ctrl.v"):
            platform.add_source(str(AQUI.parent / f))
