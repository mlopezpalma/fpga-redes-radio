# Crear un nuevo proyecto o abrir uno existente
open_project kv260_dk

# Establecer parámetros generales
set_param general.maxThreads 4

# Abrir la arquitectura de diseño (block design)
create_bd_design bd

# Crear la instancia zynq_ultra_ps_e
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0
set_property preset_kr260_som [get_ips zynq_ultra_ps_e_0]
set_property CONFIG.PCW_FPGA1_PERIPHERAL_FREQMHZ {100} [get_ips zynq_ultra_ps_e_0]
set_property CONFIG.PCW_PL0AXI_PERIPHERAL {M_AXI_HPM0_FPD} [get_ips zynq_ultra_ps_e_0]

# Crear la instancia sistolico_axi
create_bd_cell -type ip -vlnv libro-fpga:libro:sistolico_axi:1.0 sistolico_axi_0
set_property CONFIG.AXI_TDATA_WIDTH {64} [get_bd_cells sistolico_axi_0]
set_property CONFIG.TUSER_WIDTH {1} [get_bd_cells sistolico_axi_0]
set_property CONFIG.TLAST_WIDTH {1} [get_bd_cells sistolico_axi_0]

# Crear la instancia axi_dma
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0
set_property MM2S_DWIDTH 64 [get_bd_cells axi_dma_0]
set_property S2MM_DWIDTH 64 [get_bd_cells axi_dma_0]

# Crear la instancia axis_dwidth_converter
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter axis_dwidth_converter_0
set_property M_TDATA_WIDTH 384 [get_bd_cells axis_dwidth_converter_0]
set_property S_TDATA_WIDTH 64 [get_bd_cells axis_dwidth_converter_0]

# Crear la instancia smartconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc_0

# Crear la instancia xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat_0
set_property C_INWIDTH {3} [get_bd_cells xlconcat_0]
set_property C_OUTWIDTH {1} [get_bd_cells xlconcat_0]

# Crear la instancia assign_address_offset
create_bd_cell -type ip -vlnv xilinx.com:ip:assign_address_offset assign_address_offset_0
set_property S_AXI_AWIDTH {32} [get_bd_cells assign_address_offset_0]
set_property S_AXI_DWIDTH {64} [get_bd_cells assign_address_offset_0]

# Crear la instancia smartconnect para datos
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc_data_0

# Asignar segmentos de dirección
set_bd_addr_seg [get_bd_addr_segs /sc_data_0/HP0_DDR_LOWOCM] 0x43C00000 0x10000000

# Conectar las interfaces
make_bd_pins_external [get_bd_pins axi_dma_0/mm2s_introut]
make_bd_pins_external [get_bd_pins axi_dma_0/s2mm_introut]
make_bd_pins_external [get_bd_pins axi_dma_0/irq]

connect_bd_intf_net [get_bd_intf_nets /zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_dma_0/mm2s_axi]
connect_bd_intf_net [get_bd_intf_nets /axi_dma_0/m_axis_mm2s] [get_bd_intf_pins axis_dwidth_converter_0/S_TDATA]
connect_bd_intf_net [get_bd_intf_nets /axis_dwidth_converter_0/M_TDATA] [get_bd_intf_pins sistolico_axi_0/s_axis_ab]
connect_bd_intf_net [get_bd_intf_nets /sc_data_0/HP0_DDR_LOWOCM] [get_bd_intf_pins axi_dma_0/m_axi_s2mm]
connect_bd_intf_net [get_bd_intf_nets /axi_dma_0/s_AXIS_TDATA] [get_bd_intf_pins sistolico_axi_0/m_axis_c]
connect_bd_intf_net [get_bd_intf_nets /zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_intf_pins xlconcat_0/dout[0]]
connect_bd_intf_net [get_bd_intf_nets /axi_dma_0/mm2s_introut] [get_bd_intf_pins assign_address_offset_0/addr]
connect_bd_intf_net [get_bd_intf_nets /axi_dma_0/s2mm_introut] [get_bd_intf_pins assign_address_offset_0/data]
connect_bd_intf_net [get_bd_intf_nets /axi_dma_0/irq] [get_bd_intf_pins assign_address_offset_0/valid]

# Validar el diseño
validate_bd_design -force

# Juzgar la validación del diseño con ip_vivado.py
exec ./tools/ip_vivado.py validate_bd_design
