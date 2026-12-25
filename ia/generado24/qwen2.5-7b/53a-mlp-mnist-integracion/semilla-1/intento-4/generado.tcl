set_param general.maxThreads 4

# Crear el IP core c_processing_system7
create_ip -name c_processing_system7 -module_name c_processing_system7

current_bd_design [get_files [glob *.bd]]

update_compile_order -fileset sources_1

# Configurar las propiedades del IP core c_processing_system7
set_property -dict [list CONFIG.PSU_VERSION {1.4} CONFIG.C RehabMode 1] [get_ips c_processing_system7]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_vip:2.1 axi_vip_0
create_bd_pin -dir O -type rst s_axilite_aresetn
create_bd_pin -dir I -type clk s_axilite_clk

set_property CONFIG.PROTOCOL {AXI4LITE} [get_bd_pins s_axilite_aclk]
set_property CONFIG.AXI_PROTOCOL {AXI4LITE} [get_bd_pins s_axilite_aclk]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
set_property -dict [list CONFIG.NUM_MI 1 CONFIG.NUM_SI 1] [get_bd_cells axi_interconnect_0]
create_bd_pin -dir I -type clk s_axilite_aclk
create_bd_pin -dir O -type rst s_axilite_aresetn

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property CONFIG.PSU_VERSION {1.4} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.C RehabMode 1 [get_bd_cells zynq_ultra_ps_e_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
create_bd_pin -dir O -type rst sys_rst_out

create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 smartconnect_0
set_property -dict [list CONFIG.NUM_SI 1 CONFIG.NUM_MI 2] [get_bd_cells smartconnect_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:libro-fpga:libro:mlp_axi:1.0 mlp_axi_0
set_property -dict [list S_AXIS_IMG_DATA_WIDTH 64 M_AXIS_C_DATA_WIDTH 40] [get_bd_cells mlp_axi_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.SSCS_AXIS_DATA_WIDTH 64 CONFIG.MSSC_AXIS_DATA_WIDTH 64] [get_bd_cells axi_dma_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1 axis_subset_converter_0
set_property -dict [list S_TDATA_NUM_BYTES.VALUE_SRC USER S_TDATA_NUM_BYTES 5 M_TDATA_NUM_BYTES 8] [get_bd_cells axis_subset_converter_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 smartconnect_1
set_property -dict [list CONFIG.NUM_SI 2 CONFIG.NUM_MI 1] [get_bd_cells smartconnect_1]

create_bd_pin -dir I -type clk pl_clk0
create_bd_pin -dir O -type interrupt pl_ps_irq0

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS 3] [get_bd_cells xlconcat_0]

connect_bd_net [get_bd_pins axi_dma_0/mm2s_introut] [get_bd_pins xlconcat_0/in_0]
connect_bd_net [get_bd_pins axi_dma_0/s2mm_introut] [get_bd_pins xlconcat_0/in_1]
connect_bd_net [get_bd_pins mlp_axi_0/irq] [get_bd_pins xlconcat_0/in_2]

connect_bd_net [get_bd_pins smartconnect_0/M00_ACLK] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins smartconnect_0/M00_ARESETN] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
connect_bd_net [get_bd_pins mlp_axi_0/s_axis_img_aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins mlp_axi_0/s_axis_img_aresetn] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]

connect_bd_net [get_bd_pins smartconnect_0/S00_ACLK] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins smartconnect_0/S00_ARESETN] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]

connect_bd_net [get_bd_pins axi_dma_0/m_axi_mm2s] [get_bd_intf_pins smartconnect_0/M00_AXI]
connect_bd_net [get_bd_pins axis_subset_converter_0/s_axis_tdata] [get_bd_pins mlp_axi_0/m_axis_c]
connect_bd_net [get_bd_pins axi_dma_0/s_axi_control] [get_bd_intf_pins smartconnect_1/S00_AXI]

connect_bd_net [get_bd_pins smartconnect_1/M00_ACLK] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins smartconnect_1/M00_ARESETN] [get_bd_pins proc_sys_reset_0/peripheral_aresetn]

connect_bd_net [get_bd_pins axi_dma_0/m_axi_s2mm] [get_bd_intf_pins smartconnect_1/S01_AXI]
connect_bd_net [get_bd_pins axis_subset_converter_0/m_axis_tdata] [get_bd_pins mlp_axi_0/s_axis_img]

connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pin xlconcat_0/ dout]
connect_bd_address -m 16 -s 32 [get_bd_intf_pins axi_dma_0/m_axi_mm2s] [get_bd_intf_pins S_AXI_HP0_FPD]

validate_bd_design
