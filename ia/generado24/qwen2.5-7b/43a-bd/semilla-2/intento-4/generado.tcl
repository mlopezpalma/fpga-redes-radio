set_param general.maxThreads 4
create_project kv260_nco_axi [file join [get_property directory [current_fileset]] "kv260_nco_axi.xpr"]
open_project [file join [get_property directory [current_fileset]] "kv260_nco_axi.xpr"]

create_bd_design "kv260_nco_axi"
set repo [lindex $::argv 0]
create_ip -v 2024.2 -vendor xilinx.com -library ip -name axi_vip -version 3.0 -module_name hpm_axi_vip
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_vip:hpm_axi_vip [get_ips hpm_axi_vip]
set_property NAME M_AXI_HPM0_FPD [get_bd_intf_pins hpm_axi_vip/M_AXI]
set_property CONFIG.PROTOCOL AXI4LITE [get_bd_intf_pins M_AXI_HPM0_FPD]

create_ip -v 2024.2 -vendor xilinx.com -library ip -name axi_vip -version 3.0 -module_name sc_axi_vip
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_vip:sc_axi_vip [get_ips sc_axi_vip]
set_property NAME S_AXI_LITE [get_bd_intf_pins sc_axi_vip/S_AXI_LITE]

create_ip -v 2024.2 -vendor libro-fpga -library libro -name nco_axi -version 1.0 -module_name nco
create_bd_cell -type ip -vlnv libro-fpga:libro:nco_axi:1.0 [current_design]
set_property NAME nco [get_bd_cells nco_axi]
set_property CONFIG.FREQ_IN_HZ 100000000 [get_bd_ports pl_clk0]

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 [current_design]
set_property NAME PS_zynq_ultra_ps_e [get_bd_cells zynq_ultra_ps_e]
apply_bd_automation -rule xil_default_adf_rule -config {address_offset 0x40000000 memory_base_address {} memory_end_address {} s_axi_control_address_width 32 s_axi_control_data_width 32} [get_bd_intf_pins PS_zynq_ultra_ps_e/M_AXI_HPM0_FPD]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 [current_design]
set_property NAME SC [get_bd_cells axi_interconnect]
set_property CONFIG.NUM_MI 2 [get_bd_intf_pins SC/S00_AXI]
set_property CONFIG.NUM_SI 1 [get_bd_intf_pins SC/M00_AXI]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 [current_design]
set_property NAME xlslice_seno [get_bd_cells xlslice_1]
set_property CONFIG.DIN_WIDTH 32 [get_bd_ports seno]
set_property CONFIG.DO_WIDTH 8 [get_bd_ports dac[7:0]]
connect_bd_intf_net -intf_net seno_sc [get_bd_intf_pins SC/M00_AXI] [get_bd_ports seno]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 [current_design]
set_property NAME xlslice_coseno [get_bd_cells xlslice_2]
set_property CONFIG.DIN_WIDTH 32 [get_bd_ports coseno]
set_property CONFIG.DO_WIDTH 16 [get_bd_ports coseno_out]

apply_bd_automation -rule xil_default_adf_rule -config {address_offset 0x40000000 memory_base_address {} memory_end_address {} s_axi_control_address_width 32 s_axi_control_data_width 32} [get_bd_intf_pins SC/M00_AXI]

validate_bd_design
