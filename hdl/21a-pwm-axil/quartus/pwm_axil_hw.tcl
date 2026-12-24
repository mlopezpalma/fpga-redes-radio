# 21a-pwm-axil: componente de Platform Designer (Quartus) para pwm_axil.
# Agente AXI4-Lite, reloj, reset síncrono, interrupción y un conducto con
# las cuatro salidas. Se conecta al HPS de la Cyclone V (puente lightweight
# HPS-to-FPGA) o a un Nios V. No se ha ejecutado aquí (Quartus no está
# instalado): comprobar en la placa (ver MEDIDAS.md).
package require -exact qsys 16.1

set_module_property NAME pwm_axil
set_module_property DISPLAY_NAME "PWM de 4 canales AXI4-Lite (libro, 21a)"
set_module_property VERSION 1.0
set_module_property GROUP "Libro FPGA"

add_fileset QUARTUS_SYNTH QUARTUS_SYNTH "" ""
set_fileset_property QUARTUS_SYNTH TOP_LEVEL pwm_axil
add_fileset_file pwm_axil.v   VERILOG PATH ../rtl/pwm_axil.v TOP_LEVEL_FILE
add_fileset_file pwm_regs.v   VERILOG PATH ../rtl/pwm_regs.v
add_fileset_file pwm_nucleo.v VERILOG PATH ../rtl/pwm_nucleo.v

add_interface clock clock end
add_interface_port clock clk clk Input 1
add_interface reset reset end
set_interface_property reset associatedClock clock
set_interface_property reset synchronousEdges BOTH
add_interface_port reset rst reset Input 1

# agente AXI4-Lite: direcciones en bytes, 64 bytes de mapa
add_interface s_axi axi4lite end
set_interface_property s_axi associatedClock clock
set_interface_property s_axi associatedReset reset
foreach {p rol dir w} {
    s_axi_awaddr awaddr Input 6    s_axi_awvalid awvalid Input 1
    s_axi_awready awready Output 1 s_axi_wdata wdata Input 32
    s_axi_wstrb wstrb Input 4      s_axi_wvalid wvalid Input 1
    s_axi_wready wready Output 1   s_axi_bresp bresp Output 2
    s_axi_bvalid bvalid Output 1   s_axi_bready bready Input 1
    s_axi_araddr araddr Input 6    s_axi_arvalid arvalid Input 1
    s_axi_arready arready Output 1 s_axi_rdata rdata Output 32
    s_axi_rresp rresp Output 2     s_axi_rvalid rvalid Output 1
    s_axi_rready rready Input 1
} { add_interface_port s_axi $p $rol $dir $w }
# a verificar: Platform Designer puede pedir awprot y arprot; si los pide,
# se añaden como entradas sin usar en pwm_axil.v

add_interface irq interrupt end
set_interface_property irq associatedAddressablePoint s_axi
set_interface_property irq associatedClock clock
set_interface_property irq associatedReset reset
add_interface_port irq irq irq Output 1

add_interface pwm conduit end
add_interface_port pwm pwm_o salidas Output 4
