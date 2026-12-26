set_param general.maxThreads 4
create_bd_design "KV260_I2S_DMA"

# Verificar si hay un proyecto abierto y crear uno si no lo hay
if {[string equal [get_property NAME [current_project]] ""]} {
    create_project KV260_I2S_DMA ./ -force -part xck26-sfvc784-2LV-c
}

# Crear Zynq PS con preset desde la placa
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "No" apply_board_preset "Yes"} [get_bd_cells zynq_ultra_ps_e_0]

# AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# I2S IP desde el repositorio especificado
set i2s_ip [file normalize $::argv0]
create_ip -f -vendor libro-fpga -library libro -name i2s_axi -version 1.0 -module_name i2s_axi_0 -src_top_file -sysdef $i2s_ip
set_property -dict [list CONFIG.AXI4_INTERFACE {S_AXI} CONFIG.MASTER_I2S_SCLK {bclk} CONFIG.MASTER_I2S_LRCK {lrck} CONFIG.SLAVE_I2S_SDOUT {sd_out} CONFIG.SLAVE_I2S_SDIN {sd_in}] [get_ips i2s_axi_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_0/S00_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins axi_interconnect_0/s00_aresetn]

# AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.S_AXIS_TDATA_WIDTH {48} CONFIG.M_AXIS_D2S_TDATA_WIDTH {48}] [get_ips axi_dma_0]
connect_bd_intf_net [get_bd_pins axi_dma_0/S_AXIS_TX] [get_bd_intf_pins i2s_axi_0/s_axis_tx]
connect_bd_intf_net [get_bd_pins axi_dma_0/M_AXIS_RX] [get_bd_intf_pins i2s_axi_0/m_axis_rx]

# SmartConnect para DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_1

# Conectar DMA a M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins axi_interconnect_1/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_pins axi_interconnect_1/M00_AXI]

# Conectar interrupciones I2S a PL
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins axi_dma_0/pl_reset_out_n]
connect_bd_net [get_bd_pins i2s_axi_0/irq] [get_bd_pin [get_bd_intf_pins xlconcat_0/din0]]
connect_bd_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pin [get_bd_intf_pins xlconcat_0/din1]]

# Conectar SmartConnect a HPM
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_1/S00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_1/M00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]

# Conectar I2S conduits a PMOD
connect_bd_pin [get_bd_pins i2s_axi_0/bclk] [get_bd_pins axi_interconnect_1/S01_ACLK]
connect_bd_pin [get_bd_pins i2s_axi_0/lrck] [get_bd_pins axi_interconnect_1/S01_ACLK]
connect_bd_pin [get_bd_pins i2s_axi_0/sd_out] [get_bd_pins axi_interconnect_1/S01_ACLK]
connect_bd_pin [get_bd_pins i2s_axi_0/sd_in] [get_bd_pins axi_interconnect_1/M01_ACLK]

# Validar diseño
assign_bd_address
validate_bd_design

save_bd_design
