set_param general.maxThreads 4

set ip_repo_dir [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir} -part xck26-sfvc784-2LV-c
update_ip_catalog
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_design

# Create design
create_bd_design kv260

# Add components
apply_preset [get_files ${ip_repo_dir}/zynq_ultra_ps_e_0/zynq_ultra_ps_e_0.xci] {xilinx.com:ip:zynq_ultra_ps_e:1.4}
set_property CONFIG.PartsPath {} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PllClk0Source {External 100MHz} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PllRefClock0Source {Fixed 25.000 MHz} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.AxiPmaClkFrequency {} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_HPM0_FPD_DataBusWidth {32} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_HPM0_FPD_User {true} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_HPM0_FPD_UserId {} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_ProgClockSource {External 125MHz} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_SysId {0x3480000000000000} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_ProgClkDiv {} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PSU_M_AXI_HPM0_FPD_User {true} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.AxiPmaClkFrequency {} [get_bd_cells zynq_ultra_ps_e_0]

# Add IP
create_ip -name proc_sys_reset -version 5.0 -vendor xilinx.com -library ip -module_name reset_gen
create_ip -name smartconnect -version 1.0 -vendor xilinx.com -library ip -module_name sc

# Connect components
apply_bd_automation -rule xilinx.com:bd_templ:sys_reset:1.0 -config {Bus_Type {AXI Periphery} Clk_Parent {pl_clk0}} [get_bd_cells reset_gen]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins reset_gen/slowest_sync_clk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n] [get_bd_pins reset_gen/interconnect_aresetn]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_reset_out_n] [get_bd_pins reset_gen/peripheral_aresetn]

apply_bd_automation -rule xilinx.com:bd_templ:sc_single_port:1.0 -config {Clk {pl_clk0} Master {zynq_ultra_ps_e_0/M_AXI_HPM0_FPD} Master_Type {AXI4LITE} Port_Name {led_respira}} [get_bd_cells sc]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins sc/aclk]
connect_bd_net [get_bd_pins reset_gen/peripheral_aresetn] [get_bd_pins sc/aresetn]

create_ip -name libro_fpga -version 1.0 -vendor xilinx.com -library ip -module_name led_respira_0
set_property CONFIG.LED_COLOR {Red} [get_ips led_respira_0]
set_property CONFIG.BAUD_RATE {} [get_ips led_respira_0]

# Connect IP to design
connect_bd_intf_net [get_bd_intf_pins led_respira_0/S_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
connect_bd_net [get_bd_pins led_respira_0/aclk] [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
connect_bd_net [get_bd_pins led_respira_0/aresetn] [get_bd_pins reset_gen/peripheral_aresetn]

# Export ports
make_bd_pins_external [get_bd_pins sc/M_AXIS_DATA]
make_bd_pins_external [get_bd_pins sc/M_AXIS_ACLK]
make_bd_pins_external [get_bd_pins sc/M_AXIS_TVALID]
make_bd_pins_external [get_bd_pins sc/M_AXIS_TREADY]
make_bd_pins_external [get_bd_pins sc/M_AXIS_TDATA]

# Assign addresses
assign_bd_address -range 0x40000000-0x400000ff -offset 0x40000000 [get_bd_addr_segs zynq_ultra_ps_e_0/M_AXI_HPM0_FPD/Reg]

# Validate and save
validate_bd_design
save_bd_design

puts "Diseño guardado exitosamente."
