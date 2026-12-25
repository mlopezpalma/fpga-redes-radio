set_param general.maxThreads 4

create_project proj KV260 -part xck26-sfvc784-2LV-c
read_ip /ruta/a/tu/ip/nco_axi_1.0.xci
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]

update_compile_order -fileset sources_1

create_bd_design "design_1"

apply_bd_automation -rule xilinx.com:bd_rule:processor -config {has_debug false has_memory false has_l2_cache_port 0} -dir / -mode new [get_bd_cells zynq_ultra_ps_e_0]
set_property preset {\Kria KV260 Zynq UltraPS E (1.4)} [get_bd_cells zynq_ultra_ps_e_0]

create_bd_cell -type ip -vlnv libro-fpga:libro:nco_axi:1.0 nco_axi_0
set_property CONFIG.AxiAddrWidth 32 [get_bd_intf_pins nco_axi_0/M_AXI]
set_property CONFIG.ClkFreq 100 [get_bd_cells nco_axi_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0
create_bd_port -dir O -from 7 -to 0 dac
create_bd_port -dir O -width 16 coseno

set_property CONFIG.NUM_SI 2 [get_bd_cells axi_interconnect_0]
set_property CONFIG.NUM_MI 1 [get_bd_cells axi_interconnect_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 xlslice_0
set_property -dict [list Ssel {} Sdata {2 3 4 5} Sdata-enable {} Odata {dac]} [get_bd_cells xlslice_0]
connect_bd_intf_net [get_bd_intf_pins nco_axi_0/conduit_seno] [get_bd_intf_pins xlslice_0/In]

connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/M00_AXI] [get_bd_intf_pins nco_axi_0/M_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S01_ASI] [get_bd_intf_pins xlslice_0/Out]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0
apply_bd_automation -rule xilinx.com:bd_rule:processor -config {has_debug false has_memory false has_l2_cache_port 0} [get_bd_cells zynq_ultra_ps_e_0]

connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_0/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_b] [get_bd_pins proc_sys_reset_0/slowest_sync_out]

validate_bd_design
assign_bd_address
