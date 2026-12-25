# Establece el número máximo de hilos a 4
set_param general.maxThreads 4

# Carga la plataforma KV260
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Abre el diseño de bloques
open_bd_design

# Agrega la IP zynq_ultra_ps_e con apply_board_preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:2.1.10 -name zynq_ultra_ps_e
apply_board_preset [get_bd_cells zynq_ultra_ps_e]

# Agrega la IP M_AXI_HPM0_FPD de 32 bits
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_bridge:2.1.14 -name M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M00_AXI_DATA_WIDTH {32} CONFIG.M00_AXI_ADDR_WIDTH {32}] [get_bd_cells M_AXI_HPM0_FPD]

# Agrega la IP libro-fpga:libro:soc_axi:1.0 (SoC PicoRV32 de 19 bits)
create_bd_cell -type ip -vlnv libro-fpga:libro:soc_axi:1.0 -name libro_fpga_libro_soc_axi_1_0
set_property -dict [list CONFIG.s_axi_addr_width {32} CONFIG.s_axi_data_width {32}] [get_bd_cells libro_fpga_libro_soc_axi_1_0]

# Conecta la IP libro-fpga:libro:soc_axi:1.0 al PS mediante un AXI SmartConnect
connect_bd_net -net s_axi_aclk [get_bd_pins libro_fpga_libro_soc_axi_1_0/s_axi_aclk] [get_bd_pins zynq_ultra_ps_e/pl_clk0]
connect_bd_net -net s_axi_arvalid [get_bd_pins libro_fpga_libro_soc_axi_1_0/s_axi_arvalid] [get_bd_pins zynq_ultra_ps_e/pl_ps_irq0]

# Conecta la IP libro-fpga:libro:soc_axi:1.0 a un AXI4-Stream Data FIFO de 512 palabras
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_vdma:2.0.16 -name axi4_stream_fifo_512w32d
set_property -dict [list CONFIG.M_AXIS_DATA_WIDTH {32} CONFIG.M_AXIS_TDATA_NUM_BYTES {4}] [get_bd_cells axi4_stream_fifo_512w32d]

# Conecta la IP libro-fpga:libro:soc_axi:1.0 al AXI4-Stream Data FIFO
connect_bd_net -net m_axis_salida [get_bd_pins libro_fpga_libro_soc_axi_1_0/m_axis_salida] [get_bd_pins axi4_stream_fifo_512w32d/M_AXIS]

# Conecta la IP libro-fpga:libro:soc_axi:1.0 a un puerto externo
connect_bd_net -net m_axis_salida [get_bd_pins axi4_stream_fifo_512w32d/M_AXIS] [get_bd_ports M_AXIS]

# Asigna la dirección del puerto externo
assign_bd_address -net m_axis_salida [get_bd_ports M_AXIS]

# Valida el diseño
validate_bd_design

# Exporta el diseño a un archivo HDL
export_design -format hdl -view all
