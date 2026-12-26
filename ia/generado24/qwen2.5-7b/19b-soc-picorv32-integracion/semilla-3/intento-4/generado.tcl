set_param general.maxThreads 4
create_project kv260_dsgn . -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]

# Zynq UltraPS E
add_instance zynq_ultra_ps_e 0
set_property CONFIG.PSU_VERSION "3.0" [get_filesets sim_1]
set_property CONFIG.PCW_USE_M_AXI_GP0 0 [current_design]
set_property CONFIG.PCW_USE_S_AXI_HP0 0 [current_design]
set_property CONFIG.PCW_USE_M_AXI_HPM0_FPD 1 [current_design]
set_property CONFIG.PCW_M_AXI_HPM0_FPD_ADDR_WIDTH 32 [current_design]
set_property CONFIG.PCW_PL0_TOPLINK_CLK_FREQ_HZ {100000000} [current_design]

# SocPicoRV32 IP
create_ip -name libro-fpga -version 1.0 -vendor libro.fpga.ip -library ip -module_name soc_pico_rv32
set_property "ip_repo_paths" "$ip_dir" [get_filesets]
update_ip_catalog
generate_target all [get_files $ip_dir/libro-fpga_1.0/sources_1/ip/soc_pico_rv32/soc_pico_rv32.srcs/sources_1/new/*.sv]
add_instance soc_pico_rv32 0
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect soc_connect
set_property CONFIG.NUM_SI {1} [get_bd_cells soc_connect]
set_property CONFIG.NUM_MI {1} [get_bd_cells soc_connect]
add_port aclk pl_clk0
add_port aresetn Processor_System_Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect sc_0
set_property CONFIG.S_AXI_TYPE {32} [get_bd_cells sc_0]
set_property CONFIG.ACLK_FREQ_HZ 100000000 [get_bd_cells sc_0]
create_bd_port -dir O -from 3 -to 0 s_axi
connect_bd_intf_net [get_bd_intf_pins soc_pico_rv32/s_axi] [get_bd_ports s_axi]
create_bd_port -dir O m_axis_salida
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo axis_fifo_0
set_property CONFIG.TDATA_NUM_BYTES {4} [get_bd_cells axis_fifo_0]
set_property CONFIG.FIFO_DEPTH 512 [get_bd_cells axis_fifo_0]
connect_bd_intf_net [get_bd_intf_pins sc_0/M_AXIS] [get_bd_intf_pins axis_fifo_0/M_AXIS]
connect_bd_port m_axis_salida [get_bd_ports m_axis_salida]
create_bd_port -dir O pl_ps_irq0
connect_bd_net [get_bd_pins soc_pico_rv32/irq] [get_bd_ports pl_ps_irq0]

# Configure and validate the design
apply_board_preset
assign_bd_address
validate_bd_design
