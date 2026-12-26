set_param general.maxThreads 4
create_project kv260_i2s_axi Vivado_batch -part xck26-sfvc784-2LV-c

# Leer el archivo de IP desde la ruta proporcionada como primer argumento
read_ip [lindex $argv 0]
update_ip_catalog

# Crear Zynq PS con preset del board
create_bd_design "zynq_ultra_ps_e_0"
set_property preset_type board_preset [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_VERSION "1.4" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_PPS_PERIPHERALS {pl_clk0} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_NUM_MIPI_DSI 0 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C_FAMILY "kv260_som" [get_bd_cells zynq_ultra_ps_e_0]

# Crear AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# Crear I2S IP
create_ip -name i2s_axi -vendor libro-fpga.ip.libro -library fpga -version 1.0 -module_name i2s_axi_0
set_property -dict [list CONFIG.I2S_TYPE {30a} CONFIG.BRIDGE_MODE {AXI4LITE}] [get_ips i2s_axi_0]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M_M01_AXIS] [get_bd_intf_pins i2s_axi_0/S_AXI]

# Crear AXI DMA
create_ip -name axi_dma -vendor xilinx.com -library ip -version 7.1 -module_name axi_dma_0
set_property -dict [list CONFIG.SIMPLE_MODE {false} CONFIG.M_AXIS_DATA_WIDTH {48}] [get_ips axi_dma_0]
connect_bd_intf_net [get_bd_intf_pins i2s_axi_0/s_axis_tx] [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM] [get_bd_intf_pins i2s_axi_0/m_axis_rx]

# Crear SmartConnect para DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_1

# Conectar DMA a PS
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins axi_interconnect_1/M_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_CONTROL] [get_bd_intf_pins axi_interconnect_1/S_AXI]

# Conectar I2S a PMOD
set i2s_bclk [create_bd_port -dir O -from 0 -to 0 bclk]
set i2s_lrck [create_bd_port -dir O -from 0 -to 0 lrck]
set i2s_sd_out [create_bd_port -dir O -from 0 -to 31 sd_out]
set i2s_sd_in [create_bd_port -dir I -from 0 -to 31 sd_in]

connect_bd_net [get_bd_pins axi_interconnect_1/M01_axis_aclk] $i2s_bclk
connect_bd_net [get_bd_pins axi_interconnect_1/M01_axis_aresetn] $i2s_lrck
connect_bd_net [get_bd_pins i2s_axi_0/bclk_out] $i2s_bclk
connect_bd_net [get_bd_pins i2s_axi_0/lrck_out] $i2s_lrck
connect_bd_net [get_bd_pins i2s_axi_0/sd_out] $i2s_sd_out
connect_bd_net [get_bd_pins i2s_axi_0/sd_in] $i2s_sd_in

# Crear SmartConnect para reset de PS
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_2

# Conectar I2S reset a PS
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] [get_bd_intf_pins axi_interconnect_2/M_AXI]
connect_bd_intf_net [get_bd_intf_pins i2s_axi_0/pl_resetn_out] [get_bd_intf_pins axi_interconnect_2/S_AXI]

# Crear xlconcat para interrupciones
create_ip -name xlconcat -vendor xilinx.com -library ip -version 2.1 -module_name xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {3}] [get_ips xlconcat_0]
connect_bd_intf_net [get_bd_pins i2s_axi_0/pl_ps_irq0] [get_bd_intf_pins xlconcat_0/In0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/m_axi_MM2S] [get_bd_intf_pins xlconcat_0/In1]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/s_axi_control_int] [get_bd_intf_pins xlconcat_0/In2]

# Conectar reloj y reset
set_property C_CLK_FREQ 100000000 [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_1/M01_axis_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins i2s_axi_0/pl_resetn_out]

# Validar diseño
assign_bd_address
validate_bd_design
