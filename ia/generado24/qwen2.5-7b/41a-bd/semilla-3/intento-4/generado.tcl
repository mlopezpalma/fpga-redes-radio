set_param general.maxThreads 4
create_project kv260_stereo_sad_axi kv260_stereo_sad_axi -part xck26-sfvc784-2LV-c
read_ip /home/manuel/proyectos/fabrica-agentes/80-Productos/Libro-024/repo/.construccion/ia24/ipvivado/41a-estereo-sad/repo/libro-fpga/libro:estereo_sad_axi/1.0
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Create Zynq Ultra PS with preset
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "No" apply_board_preset "Yes"} [get_bd_cells zynq_ultra_ps_e_0]
set_property clock_freq 100000 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]

# Create AXI4-Stream Data FIFO
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_data_fifo_s_axis_par
create_bd_pin_external s_axis_par
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins axis_data_fifo_s_axis_par/s_AXIS_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins axis_data_fifo_s_axis_par/s_AXIS_ARESETN]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_data_fifo_m_axis_disp
create_bd_pin_external m_axis_disp
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] [get_bd_pins axis_data_fifo_m_axis_disp/m_AXIS_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins axis_data_fifo_m_axis_disp/m_AXIS_ARESETN]

# Connect IP to FIFOs
connect_bd_intf_net -intfnet [get_bd_intf_nets s_axis_par] -master [get_bd_intf_pins axis_data_fifo_s_axis_par/M_AXIS]
connect_bd_intf_net -intfnet [get_bd_intf_nets m_axis_disp] -slave [get_bd_intf_pins axis_data_fifo_m_axis_disp/S_AXIS]

# Apply SmartConnect and Processor System Reset
apply_bd_automation -rule xilinx.com:bd_rule:smartconnect -config {sld_order 100 single_interface 0 auto_generation 1} [get_bd_cells axi_smc_0]
apply_bd_automation -rule xilinx.com:bd_rule:proc_sys_reset -config {use_sys_rst 0 use_dcm 0 use_bram_for_reset 0 slowest_sync_path_in_sys_rst 0 async_reduced 0 dist_rst_reg 1 dist_rst_width 32 includearsers_1

# Assign addresses and validate design
assign_bd_address [get_bd_addr_segs {zynq_ultra_ps_e_0/S_AXI_HP0} -range 32]
validate_bd_design
