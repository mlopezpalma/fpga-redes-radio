# Establecer la cantidad de hilos a 4
set_param general.maxThreads 4

# Abrir el proyecto (si no existe, crea uno nuevo)
if { [file exists ./kv260_som.xpr] } {
    open_project ./kv260_som.xpr
} else {
    new_project -name kv260_som -part xilinx.com:kv260_som:part0:1.4
}

# Crear un bloque zynq_ultra_ps_e con apply_board_preset
create_bd_design -name my_design
create_bd_instance -ref_name my_design/zynq_ultra_ps_e_0 -type ip xilinx.com:zynq_ultra_ps_e:1.1 {name zynq_ultra_ps_e_0}
set_property -dict [list CONFIG.PS_MASTER_AXI_NAME {M_AXI_HPM0_FPD}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.C_CLK0_FREQ {100000} CONFIG.C_CLK1_FREQ {100000}] [get_bd_cells zynq_ultra_ps_e_0]

# Crear un bloque ganancia_axi
create_bd_instance -ref_name my_design/ganancia_axi_0 -type ip libro-fpga:libro:ganancia_axi:1.0 {name ganancia_axi_0}
set_property -dict [list CONFIG.S_AXI_NAME {s_axi}] [get_bd_cells ganancia_axi_0]
set_property -dict [list CONFIG.ACLK {pl_clk0}] [get_bd_cells ganancia_axi_0]
set_property -dict [list CONFIG.ARESETN {Processor_System_Reset_1}] [get_bd_cells ganancia_axi_0]

# Crear un bloque AXI DMA
create_bd_instance -ref_name my_design/axi_dma_s2mm_0 -type ip xilinx.com:ip:axidma_rtl:7.1 {name axi_dma_s2mm_0}
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {16} CONFIG.S2MM_DATA_WIDTH {16}] [get_bd_cells axi_dma_s2mm_0]
set_property -dict [list CONFIG.AXIM_M_AXIS_MM2S_NAME {M_AXIS_MM2S}] [get_bd_cells axi_dma_s2mm_0]
set_property -dict [list CONFIG.AXI_S_AXIS_S2MM_NAME {m_axis_y}] [get_bd_cells axi_dma_s2mm_0]
set_property -dict [list CONFIG.MM2S_SLV_AXI_NAME {S_AXI_HP0_FPD}] [get_bd_cells axi_dma_s2mm_0]
set_property -dict [list CONFIG.S2MM_MST_AXI_NAME {S_AXI_HP0_FPD}] [get_bd_cells axi_dma_s2mm_0]

# Crear un bloque xlconcat
create_bd_instance -ref_name my_design/xlconcat_0 -type ip xilinx.com:ip:xlconcat:2.1 {name xlconcat_0}
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells xlconcat_0]
set_property -dict [list CONFIG.PORT_ENABLES {mm2s_introut s2mm_introut}] [get_bd_cells xlconcat_0]

# Conectar los bloques
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins ganancia_axi_0/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn] [get_bd_cells ganancia_axi_0]
connect_bd_net [get_bd_pins ganancia_axi_0/s_axi] [get_bd_pins axi_dma_s2mm_0/m_axis_y]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins axi_dma_s2mm_0/S_AXIS_S2MM]
connect_bd_net [get_bd_pins axi_dma_s2mm_0/MM2S_SLV_AXI_NAME] [get_bd_pins xlconcat_0/PORT_mm2s_introut]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins xlconcat_0/PORT_s2mm_introut]

# Asignar direcciones
assign_bd_address -interface axi -offset 0x00000000 [get_bd_cells ganancia_axi_0]
assign_bd_address -interface axi -offset 0x10000000 [get_bd_cells axi_dma_s2mm_0]

# Validar el diseño
validate_bd_design
