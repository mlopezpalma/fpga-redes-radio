set_param general.maxThreads 4

# Parse input arguments
set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

# Create project
create_project -force kv260 ${output_dir} -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Create block design
create_bd_design kv260

# Add Zynq UltraPS E and other components
add_ip [get_ips xilinx.com:ip:zynq_ultra_ps_e:3.5] zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PCW_PLタルスケープエスケープ] [current_bd_instance [get_bd_cells /]]

# Add proc_sys_reset and SmartConnect
create_ip -name proc_sys_reset -version 5.0 -vendor xilinx.com -library ip -module_name proc_sys_reset_0
create_ip -name smartconnect -version 2.1 -vendor xilinx.com -library ip -module_name smartconnect_0

# Add MAC AXI IP
create_ip -name mac_axi -version 1.0 -vendor libro-fpga.libro -library ip -module_name mac_0
set_property -dict [list CONFIG.S_AXI {M_AXI_HPM0_FPD} CONFIG.ACLK {pl_clk0}] [get_ips mac_0]
apply_bd_automation -rule xilinx.com:bd_templatel:smartconnect -config {make_external "No" create_new_interface "Yes" master_type "SLAVE" interface_name "s_axi" } [get_bd_intf_pins mac_0/S_AXI]

# Add AXI DMA
create_ip -name axi_dma -version 7.2 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property -dict [list CONFIG.S_AXIS_ABBUSWIDTH {32} CONFIG.M_AXIS_ARBITRATION_SCHEME {ROUND_ROBIN} CONFIG.TUSER_WIDTH {0}] [get_ips axi_dma_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 axis_subset_converter_0
set_property -dict [list S_AXIS_TDATA_NUM_BYTES {5} M_AXIS_TDATA_NUM_BYTES {8}] [get_bd_cells axis_subset_converter_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S2MM] [get_bd_intf_pins axis_subset_converter_0/M_AXIS]
connect_bd_intf_net [get_bd_intf_pins mac_0/s_axi] [get_bd_intf_pins axis_subset_converter_0/S_AXIS]

# Connect AXI DMA to PS
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
add_bd_intf_port -name S_AXI_HP0_FPD -mode Master -dir O [current_bd_instance /]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins xlconcat_0/In0]
connect_bd_intf_net [get_bd_intf_pins mac_0/S_AXI] [get_bd_intf_pins xlconcat_0/In1]

# Connect interrupts
create_bd_pin -dir O -type interrupt pl_ps_irq0
connect_bd_integ_port -integ_type peripheral -mode connect_to_bus -bus S_AXI_HP0_FPD [get_bd_pins axi_dma_0/interrupt]
connect_bd_integ_port -integ_type peripheral -mode connect_to_bus -bus S_AXI_HP0_FPD [get_bd_pins xlconcat_0/In2]

# Validate and save
validate_bd_design
save_bd_design

# Add IP to project
add_files -norecurse ${ip_repo}/libro-fpga/libro/mac_axi/1.0/mac_0.xci
update_compile_order -fileset sources_1

# Generate bitstream
generate_target {all} [get_files ${output_dir}/kv260.srcs/sources_1/bd/kv260/kv260.bd]
