"""21a-pwm-axil en un SoC de LiteX: VexRiscv en la Colorlight i5 con el PWM.

Descrito, no construido: LiteX no está instalado en este equipo. Comprobar en la
placa (ver MEDIDAS.md). Con LiteX y litex-boards instalados:
    python soc_pwm.py --build          genera el Verilog, yosys y nextpnr
El bus de LiteX es Wishbone; add_slave() con un bus AXI-Lite pone el puente.
La irq queda sin conectar: el programa sondea ESTADO, como en pwm.c.
"""
import argparse
from pathlib import Path

from migen import Instance, Signal
from litex.soc.integration.builder import Builder
from litex.soc.integration.soc import SoCRegion
from litex.soc.interconnect import axi
from litex_boards.targets.colorlight_i5 import BaseSoC

RTL = Path(__file__).resolve().parents[1] / "rtl"


class SoCPwm(BaseSoC):
    def __init__(self, **kw):
        super().__init__(cpu_type="vexriscv", sys_clk_freq=50e6, **kw)
        b = axi.AXILiteInterface(data_width=32, address_width=32)
        self.irq_pwm, self.pwm = Signal(), Signal(4)
        self.specials += Instance(
            "pwm_axil",
            i_clk=self.crg.cd_sys.clk, i_rst=self.crg.cd_sys.rst,
            i_s_axi_awaddr=b.aw.addr[:6], i_s_axi_awvalid=b.aw.valid,
            o_s_axi_awready=b.aw.ready,
            i_s_axi_wdata=b.w.data, i_s_axi_wstrb=b.w.strb,
            i_s_axi_wvalid=b.w.valid, o_s_axi_wready=b.w.ready,
            o_s_axi_bresp=b.b.resp, o_s_axi_bvalid=b.b.valid,
            i_s_axi_bready=b.b.ready,
            i_s_axi_araddr=b.ar.addr[:6], i_s_axi_arvalid=b.ar.valid,
            o_s_axi_arready=b.ar.ready,
            o_s_axi_rdata=b.r.data, o_s_axi_rresp=b.r.resp,
            o_s_axi_rvalid=b.r.valid, i_s_axi_rready=b.r.ready,
            o_irq=self.irq_pwm, o_pwm_o=self.pwm)
        for f in ("pwm_regs.v", "pwm_nucleo.v", "pwm_axil.v"):
            self.platform.add_source(str(RTL / f))
        self.bus.add_slave("pwm", b, SoCRegion(origin=0x9000_0000, size=0x1000,
                                               cached=False))


if __name__ == "__main__":
    a = argparse.ArgumentParser()
    a.add_argument("--build", action="store_true")
    Builder(SoCPwm(), output_dir="build").build(run=a.parse_args().build)
