set_param general.maxThreads 4
create_project kv260_nco_axi kv260_nco_axi -part xck26-sfvc784-2LV-c

# Read the IP from the first argument passed to the script
read_ip [lindex $argv 0]

update_compile_order -fileset sources_1

# Create Zynq PS with preset
create_bd_design zynq_ultra_ps_e_0
apply_bd_automation -rule xilinx.com:bd_rule:zynquplus -config {board_part www.xilinx.com:kv260_som:part0:1.4} [current_bd_instance]
set_property PRESET_METADATA_FILE [get_files -filter {FILE_TYPE==Preset}] [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect sc_0
set_property -dict [list CONFIG.NUM_MI 1] [get_bd_cells sc_0]
apply_bd_automation -rule xilinx.com:bd_rule:interconnect -config {s00_axi {M00_AXI {master {}}}} [current_bd_instance]

# Create NCO AXI IP
create_bd_cell -type ip -vlnv libro-fpga:libro:nco_axi:1.0 nco_0

# Connect NCO to SC and PS
connect_bd_intf_net -intf_net s00_axis_nco [get_bd_intf_pins sc_0/S00_AXI] -dst [get_bd_intf_pins nco_0/M_AXIS]
connect_bd_addr -address_width 32 -slave [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] -master [get_bd_intf_pins sc_0/M00_AXI]

# Create XSLICE for DAC
create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice dac_slice
set_property -dict [list CONFIG.DIN_WIDTH 16 CONFIG.DIN_FROM 7 CONFIG.DIN_TO 0] [get_bd_cells dac_slice]
connect_bd_net -net nco_0/out_sine [get_bd_pins dac_slice/DIN]
assign_bd_address [get_bd_addr_segs {sc_0/S00_AXI/Reg} -offset 8 -width 16]

# Create XSLICE for COSINE
create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice cos_slice
set_property -dict [list CONFIG.DIN_WIDTH 16 CONFIG.DIN_FROM 15 CONFIG.DIN_TO 8] [get_bd_cells cos_slice]
connect_bd_net -net nco_0/out_cosine [get_bd_pins cos_slice/DIN]
assign_bd_address [get_bd_addr_segs {sc_0/S00_AXI/Reg} -offset 24 -width 16]

# Create Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset ps_reset
connect_bd_net -net zynq_ultra_ps_e_0/pl_clk0 [get_bd_pins ps_reset/CLOCK_IN1]
assign_bd_address [get_bd_addr_segs {sc_0/S00_AXI/Reg} -offset 40 -width 1]

# Validate design
validate_bd_design

# Export IP to repository
create_ip_run [get_files -of_objects [get_fileset sources_1] -filter {FILE_TYPE == "IP"}]
launch_runs ip_infer
wait_on_run [get_runs ip_infer]
