set_param general.maxThreads 4
create_bd_design "kv260_digital_design"

# Open the existing project and set the part
open_project -reset <your_project_name>.xpr
set_top kv260_digital_design

# Zynq Ultra PS with board preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PART {xck26-sfvc784-2LV-c}] [get_bd_cells zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.PSU_VERSION "1.4"] [get_bd_cells zynq_ultra_ps_e_0]

# Set clock and interrupt signals
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_rst
create_bd_pin -dir O -from 31 -to 0 sys_clk
create_bd_pin -dir O -name interrupt

# SmartConnect for AXI4-Lite Interface
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 sc_0
set_property -dict [list CONFIG.NUM_SI {3} CONFIG.S00_INTERFACE "AXI4_LITE" CONFIG.S01_INTERFACE "AXI4_LITE" CONFIG.S02_INTERFACE "AXI4_LITE"] [get_bd_cells sc_0]

# Systolic IP and DMA
create_bd_cell -type ip -vlnv libro-fpga:libro:sistolico_axi:1.0 systolic_ip_0
set_property -dict [list CONFIG.S_AXIS_AWIDTH {64} CONFIG.S_AXIS_TUSER_WIDTH {1} CONFIG.S_AXIS_TLAST_WIDTH {1} CONFIG.M_AXIS_CWIDTH {384}] [get_bd_cells systolic_ip_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.TCM_S2MM_ENABLE {false} CONFIG.S_AXIS_DATA_WIDTH {64} CONFIG.M_AXI_MM2S_DATA_WIDTH {32}] [get_bd_cells axi_dma_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 axis_dwidth_converter_0
set_property -dict [list CONFIG.S_AXIS_TDATA_WIDTH {64} CONFIG.M_AXIS_TDATA_WIDTH {8}] [get_bd_cells axis_dwidth_converter_0]

# DMA Connections
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins systolic_ip_0/s_axis_ab]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins axis_dwidth_converter_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_dwidth_converter_0/M_AXIS] [get_bd_intf_pins systolic_ip_0/m_axis_c]

# SmartConnect for Data Transfer
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 sc_data_0
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.M00_INTERFACE "AXI4"] [get_bd_cells sc_data_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins sc_data_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins sc_data_0/M00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD]

# Interrupt Handling
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
set_property -dict [list CONFIG.NUM_PORTS {3}] [get_bd_cells xlconcat_0]
connect_bd_net [get_bd_pins sc_data_0/m_axi_aruser] [get_bd_pins xlconcat_0/in0]
connect_bd_net [get_bd_pins sc_data_0/m_axi_awuser] [get_bd_pins xlconcat_0/in1]
connect_bd_net [get_bd_pins sc_data_0/m_axi_ruser] [get_bd_pins xlconcat_0/in2]
connect_bd_net [get_bd_pins xlconcat_0/out] [get_bd_pin interrupt]

# Validate BD Design
validate_bd_design

# Run IP validation script
exec python3 /path/to/herramientas/ip_vivado.py -d [current_bd_file_name] -ip_repo_path /path/to/your/IP/repository
