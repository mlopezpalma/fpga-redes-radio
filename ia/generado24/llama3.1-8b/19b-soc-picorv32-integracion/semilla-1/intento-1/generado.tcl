# Establece el número máximo de hilos a 4
set_param general.maxThreads 4

# Carga la plataforma KV260
create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Agrega la IP zynq_ultra_ps_e con apply_board_preset
add_xilinx_ip -module_name zynq_ultra_ps_e -display_name Zynq UltraPS-E -path /proc/sys/dev/zynq_ultra_ps_e -vivado_version 2024.2

# Configura la IP zynq_ultra_ps_e
set_property -dict [list CONFIG.apply_board_preset {1}] [get_bd_cells zynq_ultra_ps_e]

# Agrega la IP M_AXI_HPM0_FPD de 32 bits
add_xilinx_ip -module_name M_AXI_HPM0_FPD -display_name M_AXI HPM0 FPD -path /proc/sys/dev/M_AXI_HPM0_FPD -vivado_version 2024.2

# Configura la IP M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M00_AXI_DATA_WIDTH {32} CONFIG.M00_AXI_ADDR_WIDTH {32}] [get_bd_cells M_AXI_HPM0_FPD]

# Agrega la IP libro-fpga:libro:soc_axi:1.0 (SoC PicoRV32 de 19 bits)
add_ip -module_name libro_fpga_libro_soc_axi_1_0 -library libro-fpga -path {ip_dir} -vivado_version 2024.2

# Configura la IP libro-fpga:libro:soc_axi:1.0
set_property -dict [list CONFIG.s_axi_addr_width {32} CONFIG.s_axi_data_width {32}] [get_bd_cells libro_fpga_libro_soc_axi_1_0]

# Conecta la IP libro-fpga:libro:soc_axi:1.0 al PS mediante un AXI SmartConnect
connect_bd_net -net s_axi [get_bd_pins libro_fpga_libro_soc_axi_1_0/s_axi_aclk] [get_bd_pins zynq_ultra_ps_e/pl_clk0]
connect_bd_net -net s_axi [get_bd_pins libro_fpga_libro_soc_axi_1_0/s_axi_arvalid] [get_bd_pins zynq_ultra_ps_e/pl_ps_irq0]

# Conecta la IP libro-fpga:libro:soc_axi:1.0 a un AXI4-Stream Data FIFO de 512 palabras
add_xilinx_ip -module_name axi4_stream_fifo_512w32d -display_name AXI4 Stream FIFO -path /proc/sys/dev/axi4_stream_fifo -vivado_version 2024.2

# Configura la IP axi4_stream_fifo_512w32d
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
