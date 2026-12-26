# Crear y abrir un nuevo proyecto
create_project kv260_design kv260_design -part xck26-sfvc784-2LV-c

# Abrir la block design
open_bd_design [get_files kv260_design.srcs/00_top.syr]

# Establecer parámetros generales
set_param general.maxThreads 4

# Crear el componente zynq_ultra_ps_e
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0
set_property CONFIG.PSU_VERSION "1.4" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_CLK50 "100" [get_bd_cells zynq_ultra_ps_e_0]

# Crear el componente proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset proc_sys_reset_0

# Crear el componente smartconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc_0

# Crear el componente axis_dwidth_converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter dwidth_converter_0
set_property CONFIG.S_AXIS_TDATA_WIDTH 16 [get_bd_cells dwidth_converter_0]
set_property CONFIG.M_AXIS_TDATA_WIDTH 8 [get_bd_cells dwidth_converter_0]

# Crear el componente spectrograma_axi
create_bd_cell -type ip -vlnv xilinx.com:ip:libro_fpga:spectrograma_axi spectrograma_axi_0
set_property CONFIG.TUSER_WIDTH 1 [get_ips spectrograma_axi_0]

# Crear el componente palabras_axi
create_bd_cell -type ip -vlnv xilinx.com:ip:libro_fpga:palabras_axi palabras_axi_0
set_property CONFIG.S_AXIS_TDATA_WIDTH 64 [get_ips palabras_axi_0]
set_property CONFIG.M_AXIS_TDATA_WIDTH 40 [get_ips palabras_axi_0]

# Crear el componente axis_subset_converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter subset_converter_0
set_property CONFIG.S_AXIS_TDATA_WIDTH 5 [get_bd_cells subset_converter_0]
set_property CONFIG.M_AXIS_TDATA_WIDTH 8 [get_bd_cells subset_converter_0]

# Crear el componente axi_dma
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0
set_property CONFIG.SCATTER_GATHER false [get_ips axi_dma_0]

# Crear el componente xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat_irq_0

# Conectar las señales y componentes
connect_bd_net [get_bd_pins sc_0/M_AXIS] [get_bd_pins dwidth_converter_0/S_AXIS_TDATA]
connect_bd_net [get_bd_pins spectrograma_axi_0/m_axis_l] [get_bd_pins dwidth_converter_0/M_AXIS]
connect_bd_net [get_bd_pins palabras_axi_0/s_axis_esp] [get_bd_pins subset_converter_0/M_AXIS_TDATA]
connect_bd_net [get_bd_pins axi_dma_0/mm2s_s_axis_tdata] [get_bd_pins spectrograma_axi_0/m_axis_x]
connect_bd_net [get_bd_pins axi_dma_0/s2mm_m_axis_tdata] [get_bd_pins palabras_axi_0/m_axis_c]
connect_bd_net [get_bd_pins subset_converter_0/S_AXIS_TLAST] [get_bd_pins axi_dma_0/mm2s_s_axis_tlast]
connect_bd_net [get_bd_pins subset_converter_0/M_AXIS_TDATA] [get_bd_pins axi_dma_0/s2mm_m_axis_tdata]
connect_bd_intf_net -intf_net M_AXI_HPM0_FPD [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins proc_sys_reset_0/S_AXI]
connect_bd_intf_net -intf_net S_AXI_HP0_FPD [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0] [get_bd_intf_pins axi_dma_0/S_AXI]
connect_bd_intf_net -intf_net M_AXI_MM2S [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins sc_0/S00_AXI]
connect_bd_intf_net -intf_net M_AXI_S2MM [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins sc_0/M00_AXI]
connect_bd_net [get_bd_pins spectrograma_axi_0/s_axis_aresetn] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_net [get_bd_pins palabras_axi_0/m_axis_aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pins xlconcat_irq_0/In0]
connect_bd_net [get_bd_pins sc_0/irq] [get_bd_pins xlconcat_irq_0/In1]

# Asignar direcciones de memoria y validar el diseño
assign_bd_address [get_bd_addr_segs {sc_0/S00_AXI }]
validate_bd_design

# Ejecutar la validación del diseño con juge_validate
juge_validate -tool ip_vivado.py
