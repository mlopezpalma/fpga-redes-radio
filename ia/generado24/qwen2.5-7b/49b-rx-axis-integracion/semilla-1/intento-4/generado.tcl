set_param general.maxThreads 4

# Crear diseño IP si no está abierto ningún proyecto
if {[llength [get_projects]] == 0} {
    create_project -force kv260_dut .
}

# Agregar la ruta del repositorio de IP si es necesario
set_property ip_repo_paths ./ip_repo [current_project]
update_ip_catalog

# Zynq Ultra PS con preset
create_bd_design -name kv260_dut

# Establecer el preset para la PS
set_property board_part {xilinx.com:kv260_som:part0:1.4} [current_design]
set_property zynq_ultra_ps_e/u_zu_preset {KV260_SOM} [get_bd_cells zynq_ultra_ps_e]

# M_AXI_HPM0_FPD
create_bd_intf_port -name M_AXI_HPM0_FPD -dir I

# PL_CLK0 y PL_PS_IRQ0
set_property clock {pl_clk0 100.000} [get_bd_pins zynq_ultra_ps_e/pl_clk0]
create_bd_pin -dir O -type interrupt pl_ps_irq0

# Proc Sys Reset
create_ip -name proc_sys_reset -version 5.0 -library ip -module_name ps_reset
set_property -dict [list CONFIG.C_S_AXI_BASEADDR {0x48300000} CONFIG.C_S_AXI_HIGHADDR {0x4830FFFF}] [get_ips ps_reset]
connect_bd_intf_net -intf_net ps_reset_M_AXI [get_bd_intf_pins zynq_ultra_ps_e/ps_0_m_AXI] -boundary_type Normal -range 32/0

# SmartConnect
create_ip -name smartconnect -version 1.0 -library ip -module_name sc_interconnect
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.SLVS_S2MM_TDATA_NUM_BYTES {4}] [get_ips sc_interconnect]
connect_bd_intf_net -intf_net sc_interconnect_M00_AXIS [get_bd_intf_pins libro-fpga:libro:rx_axis_axi:1.0/m_axis]
connect_bd_intf_net -intf_net sc_interconnect_S00_AXI [get_bd_intf_pins ps_reset/ps_0_sys_reset_0_peripheral_aresetn]

# Book FPGA IP
create_ip -name rx_axis_axi -version 1.0 -library libro-fpga -module_name rx_axis_axi
set_property -dict [list CONFIG.AXI_DATA_WIDTH {32} CONFIG.TLAST_MODE {PAQ} CONFIG.PAQ_SAMPLES_PER_TLAST {49}] [get_ips rx_axis_axi]
connect_bd_intf_net -intf_net rx_axis_axi_m_axis [get_bd_intf_pins sc_interconnect/M00_AXIS] -range 32/0
connect_bd_intf_net -intf_net rx_axis_axi_s_axi [get_bd_intf_pins ps_reset/ps_0_sys_reset_0_peripheral_aresetn]

# DMA IP (S2MM)
create_ip -name axi_dma -version 7.1 -library ip -module_name axi_dma
set_property -dict [list CONFIG.S_AXIS_S2MM_TDATA_NUM_BYTES {4} CONFIG.MAX_BURST_LENGTH {512}] [get_ips axi_dma]
connect_bd_intf_net -intf_net axi_dma_M_AXI_S2MM [get_bd_intf_pins sc_interconnect/S00_AXI] -range 32/0
connect_bd_intf_net -intf_net axi_dma_S_AXIS_S2MM_TDATA [get_bd_intf_pins rx_axis_axi/m_axis]
create_bd_pin -dir O -from {15 0} -type rst axi_dma_s2mm_introut

# XLConcat para interrupciones
create_ip -name xlconcat -version 2.1 -library ip -module_name concat_int
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_ips concat_int]
connect_bd_intf_net -intf_net concat_int_In0 [get_bd_pins axi_dma_s2mm_introut]
connect_bd_pin -net pl_ps_irq0 [get_bd_pins concat_int/In1]

# Asignar direcciones
assign_bd_address

# Validar diseño
validate_bd_design -quiet

# Juez validation con IP package
exec ./tools/ip_vivado.py validate_bd_design
