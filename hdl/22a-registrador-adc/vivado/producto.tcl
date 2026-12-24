# 22a: el registrador de señal de la KV260, construido IP a IP (capítulo 22).
#   vivado -mode batch -source producto.tcl -tclargs <repo de IP> <salida> <N>
# Ejecuta los pasos 1..N, acumulativos; tras cada uno valida el diseño de
# bloques y lo exporta a <salida>/pasoK.json (herramientas/bd_exporta.tcl).
# Con N = 8 llega al envoltorio, el bitstream y el XSA.
#   1 PS con el preajuste de la KV260      5 AXI DMA hacia el puerto HP0
#   2 Clocking Wizard y Processor Reset    6 el IP propio (captura_adc)
#   3 SmartConnect, AXI GPIO y UART Lite   7 xlconcat de interrupciones
#   4 BRAM: controlador y memoria          8 direcciones, wrapper, bitstream
set_param general.maxThreads 4
set aqui [file normalize [file dirname [info script]]]
set ip   [file normalize [lindex $argv 0]]
set sal  [file normalize [lindex $argv 1]]
set hasta [lindex $argv 2]
source [file join $aqui .. .. .. herramientas bd_exporta.tcl]
create_project kv260_registrador $sal/proyecto -part xck26-sfvc784-2LV-c -force
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
set_property ip_repo_paths $ip [current_project]
update_ip_catalog
create_bd_design registrador

proc une {de args} {
    foreach a $args { connect_bd_net [get_bd_pins $de] [get_bd_pins $a] }
}
proc bus {de a} {
    connect_bd_intf_net [get_bd_intf_pins $de] [get_bd_intf_pins $a]
}

proc paso1 {} {
    # el procesador: DDR, MIO y relojes del preajuste; sin puertos AXI aún
    set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e ps]
    apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
        -config {apply_board_preset "1"} $ps
    set_property -dict [list \
        CONFIG.PSU__USE__M_AXI_GP0 {0} CONFIG.PSU__USE__M_AXI_GP1 {0} \
        CONFIG.PSU__USE__M_AXI_GP2 {0} CONFIG.PSU__FPGA_PL0_ENABLE {1} \
        CONFIG.PSU__FPGA_PL1_ENABLE {0} \
        CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100}] $ps
}

proc paso2 {} {
    # 150 MHz para toda la PL desde pl_clk0, y su reset sincronizado. La
    # frecuencia de entrada no se teclea: pl_clk0 da 99,999001 MHz y la
    # validación rechaza un PRIM_IN_FREQ de 100 (error BD 41-238); se
    # propaga desde el PS al conectar
    set cw [create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz reloj]
    une ps/pl_clk0 reloj/clk_in1
    set_property -dict [list CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {150.000} \
        CONFIG.RESET_TYPE {ACTIVE_LOW} CONFIG.RESET_PORT {resetn} \
        CONFIG.USE_LOCKED {true}] $cw
    une ps/pl_resetn0 reloj/resetn
    create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_pl
    une reloj/clk_out1 rst_pl/slowest_sync_clk
    une reloj/locked rst_pl/dcm_locked
    une ps/pl_resetn0 rst_pl/ext_reset_in
}

proc paso3 {} {
    # el bus de registros: HPM0 del PS, una SmartConnect y dos periféricos
    set_property -dict [list CONFIG.PSU__USE__M_AXI_GP0 {1} \
        CONFIG.PSU__MAXIGP0__DATA_WIDTH {32}] [get_bd_cells ps]
    une reloj/clk_out1 ps/maxihpm0_fpd_aclk
    set smc [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc]
    set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {2}] $smc
    bus ps/M_AXI_HPM0_FPD smc/S00_AXI
    une reloj/clk_out1 smc/aclk
    une rst_pl/interconnect_aresetn smc/aresetn
    set g [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio led]
    set_property -dict [list CONFIG.C_GPIO_WIDTH {1} CONFIG.C_ALL_OUTPUTS {1}] $g
    bus smc/M00_AXI led/S_AXI
    une reloj/clk_out1 led/s_axi_aclk
    une rst_pl/peripheral_aresetn led/s_axi_aresetn
    create_bd_port -dir O -from 0 -to 0 led
    connect_bd_net [get_bd_pins led/gpio_io_o] [get_bd_ports led]
    set u [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite uart]
    set_property CONFIG.C_BAUDRATE {115200} $u
    bus smc/M01_AXI uart/S_AXI
    une reloj/clk_out1 uart/s_axi_aclk
    une rst_pl/peripheral_aresetn uart/s_axi_aresetn
    create_bd_intf_port -mode Master -vlnv xilinx.com:interface:uart_rtl:1.0 uart
    connect_bd_intf_net [get_bd_intf_pins uart/UART] [get_bd_intf_ports uart]
    assign_bd_address
}

proc paso4 {} {
    # 8 KiB de BRAM que el PS lee y escribe por AXI
    set_property CONFIG.NUM_MI {3} [get_bd_cells smc]
    set c [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_bram_ctrl bram_ctrl]
    set_property -dict [list CONFIG.SINGLE_PORT_BRAM {1} \
        CONFIG.PROTOCOL {AXI4LITE}] $c
    create_bd_cell -type ip -vlnv xilinx.com:ip:blk_mem_gen bram
    bus smc/M02_AXI bram_ctrl/S_AXI
    bus bram_ctrl/BRAM_PORTA bram/BRAM_PORTA
    une reloj/clk_out1 bram_ctrl/s_axi_aclk
    une rst_pl/peripheral_aresetn bram_ctrl/s_axi_aresetn
    assign_bd_address
    set s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] \
        -filter {NAME =~ *bram_ctrl*}]
    set_property range 8K $s
}

proc paso5 {} {
    # el DMA de flujo a memoria (S2MM) y su camino a la DDR por HP0
    set_property -dict [list CONFIG.PSU__USE__S_AXI_GP2 {1} \
        CONFIG.PSU__SAXIGP2__DATA_WIDTH {128}] [get_bd_cells ps]
    set_property CONFIG.NUM_MI {4} [get_bd_cells smc]
    set d [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma dma]
    set_property -dict [list CONFIG.c_include_sg {0} \
        CONFIG.c_include_mm2s {0} CONFIG.c_include_s2mm {1} \
        CONFIG.c_sg_length_width {23} CONFIG.c_s_axis_s2mm_tdata_width {16} \
        CONFIG.c_m_axi_s2mm_data_width {64} CONFIG.c_s2mm_burst_size {16}] $d
    bus smc/M03_AXI dma/S_AXI_LITE
    set h [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect smc_hp]
    set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] $h
    bus dma/M_AXI_S2MM smc_hp/S00_AXI
    bus smc_hp/M00_AXI ps/S_AXI_HP0_FPD
    une reloj/clk_out1 dma/s_axi_lite_aclk dma/m_axi_s2mm_aclk smc_hp/aclk \
        ps/saxihp0_fpd_aclk
    une rst_pl/peripheral_aresetn dma/axi_resetn
    une rst_pl/interconnect_aresetn smc_hp/aresetn
    assign_bd_address
}

proc paso6 {} {
    # el IP propio, sacado del catálogo como cualquier otro
    set_property CONFIG.NUM_MI {5} [get_bd_cells smc]
    create_bd_cell -type ip -vlnv libro-fpga:libro:captura_adc:1.0 adc
    bus smc/M04_AXI adc/S_AXI_LITE
    bus adc/M_AXIS dma/S_AXIS_S2MM
    une reloj/clk_out1 adc/clk
    une rst_pl/peripheral_reset adc/rst
    create_bd_port -dir O adc_cs_n
    create_bd_port -dir O adc_sclk
    create_bd_port -dir I adc_sdo
    connect_bd_net [get_bd_pins adc/adc_cs_n] [get_bd_ports adc_cs_n]
    connect_bd_net [get_bd_pins adc/adc_sclk] [get_bd_ports adc_sclk]
    connect_bd_net [get_bd_ports adc_sdo] [get_bd_pins adc/adc_sdo]
    assign_bd_address
}

proc paso7 {} {
    # dos interrupciones (fin de DMA y muestra perdida) a pl_ps_irq0
    set_property CONFIG.PSU__USE__IRQ0 {1} [get_bd_cells ps]
    set i [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat irq]
    set_property CONFIG.NUM_PORTS {2} $i
    une dma/s2mm_introut irq/In0
    une adc/irq irq/In1
    une irq/dout ps/pl_ps_irq0
}

proc paso8 {} {
    # el editor de direcciones: cada esclavo en una ventana alineada
    foreach {nombre base rango} {
        led 0xA0000000 64K  uart 0xA0010000 64K  bram_ctrl 0xA0020000 8K
        dma 0xA0030000 64K  adc 0xA0040000 4K
    } {
        set s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps/Data] \
            -filter "NAME =~ SEG_${nombre}_*"]
        set_property offset $base $s
        set_property range $rango $s
    }
}

set notas {
    1 "PS del Zynq UltraScale+ con el preajuste de la KV260"
    2 "Clocking Wizard y Processor System Reset"
    3 "SmartConnect, AXI GPIO y AXI UART Lite"
    4 "AXI BRAM Controller y Block Memory Generator"
    5 "AXI DMA (S2MM) y SmartConnect hacia HP0"
    6 "el IP propio captura_adc"
    7 "xlconcat de interrupciones"
    8 "direcciones fijadas en el editor de direcciones"
}
for {set k 1} {$k <= $hasta} {incr k} {
    paso$k
    set ok [bd_exporta $sal/paso$k.json $k [dict get $notas $k]]
    puts "PASO $k validado=$ok"
    if {!$ok} { error "el paso $k no valida" }
}
save_bd_design
if {$hasta < 8} { return }

# envoltorio, restricciones, síntesis, implementación, bitstream y XSA
set bd [get_files registrador.bd]
make_wrapper -files $bd -top
set gen $sal/proyecto/kv260_registrador.gen/sources_1/bd/registrador
add_files -norecurse $gen/hdl/registrador_wrapper.v
add_files -fileset constrs_1 -norecurse [file join $aqui kv260_pmod.xdc]
set_property top registrador_wrapper [current_fileset]
# -jobs 1: con -jobs 4 las síntesis fuera de contexto en paralelo pasaron de 8 GB
# y el núcleo mató una (2026-12-24, «memoria agotada al sintetizar»)
launch_runs impl_1 -to_step write_bitstream -jobs 1
wait_on_run impl_1
open_run impl_1
report_utilization -file $sal/util.txt
report_utilization -hierarchical -file $sal/util_jerarquia.txt
report_timing_summary -file $sal/tiempos.txt
report_clocks -file $sal/relojes.txt
file copy -force [glob $sal/proyecto/kv260_registrador.runs/impl_1/*.bit] \
    $sal/registrador.bit
file copy -force [glob $gen/hw_handoff/registrador.hwh] $sal/registrador.hwh
write_hw_platform -fixed -include_bit -force $sal/registrador.xsa
