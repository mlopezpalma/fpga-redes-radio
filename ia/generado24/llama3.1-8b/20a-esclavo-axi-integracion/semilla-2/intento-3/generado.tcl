# Abrir o crear un proyecto
open_project -set_name kv260_som

# Configuración inicial
set_param general.maxThreads 4

# Crear el bloque zynq_ultra_ps_e con apply_board_preset
create_bd_design -name kv260_som
add_files [glob -nocomplain -directory {path/to/ip_dir} libro-fpga/libro/mem_axi4_axi/*.xci]
set_part xck26-sfvc784-2LV-c

# Crear el bloque zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.4 {kv260_som/zynq_ultra_ps_e_0}
set_property -dict [list CONFIG.PS_MIO_WIDTH {32} CONFIG.MMCM_CLKFB MüLLER 100MHz] [get_bd_cells kv260_som/zynq_ultra_ps_e_0]

# Crear el bloque M_AXI_HPM0_FPD de 32 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:m_axi_hp:2.1 {kv260_som/M_AXI_HPM0_FPD_0}
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {32} CONFIG.S_AXIS_DATA_WIDTH {32}] [get_bd_cells kv260_som/M_AXI_HPM0_FPD_0]

# Crear el bloque mem_axi4_axi de la biblioteca libro-fpga
create_bd_cell -type ip -vlnv libro-fpga:libro:mem_axi4_axi:1.0 {kv260_som/mem_axi4_axi_0}
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.M_AXI_WIDTH {32}] [get_bd_cells kv260_som/mem_axi4_axi_0]

# Crear el bloque AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 {kv260_som/AXI_SmartConnect_0}
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.M_AXI_WIDTH {32}] [get_bd_cells kv260_som/AXI_SmartConnect_0]

# Crear el bloque AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 {kv260_som/AXI_DMA_0}
set_property -dict [list CONFIG.S_AXI_WIDTH {32} CONFIG.M_AXI_WIDTH {32}] [get_bd_cells kv260_som/AXI_DMA_0]

# Conectar los bloques
connect_bd_net [get_bd_pins kv260_som/zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins kv260_som/M_AXI_HPM0_FPD_0/aclk]
connect_bd_net [get_bd_pins kv260_som/zynq_ultra_ps_e_0/pl_resetn] [get_bd_pins kv260_som/AXI_SmartConnect_0/sresetn]
connect_bd_net [get_bd_pins kv260_som/mem_axi4_axi_0/s_axi_aclk] [get_bd_pins kv260_som/zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins kv260_som/AXI_SmartConnect_0/m_axi_aclk] [get_bd_pins kv260_som/zynq_ultra_ps_e_0/pl_clk0]

# Asignar direcciones a los bloques
assign_bd_address -interface axi [get_bd_cells kv260_som/M_AXI_HPM0_FPD_0] {0x00000000 0x10000000}
assign_bd_address -interface axi [get_bd_cells kv260_som/mem_axi4_axi_0] {0x20000000 0x30000000}

# Validar el diseño
validate_bd_design

# Exportar el diseño a un archivo HDL
write_bd_tcl -force kv260_som.tcl
