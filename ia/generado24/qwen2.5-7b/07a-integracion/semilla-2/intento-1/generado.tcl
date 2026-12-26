set_param general.maxThreads 4
set repo_ip [lindex $argv 0]
set out_dir [lindex $argv 1]

create_project kv260 ${out_dir}/kv260 -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_compile_order -fileset sources_1

# Create kv260 block design with zynq_ultra_ps_e and required components
create_bd_design "kv260"
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 zynq_ultra_ps_e_0
set_property CONFIG.PllRefClock {100 MHz} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.RdMmcmClkSel 2 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PlmMode 2 [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.AxiPmaClkCorr {true} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PllRefClock {100 MHz} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PllRefClock "100.000 MHz" [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.PeripheralAresetn "true" [get_bd_cells zynq_ultra_ps_e_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 ps_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_0

# Add IP core for suma_ventana_sv_axi
create_ip -name suma_ventana_sv_axi -version 1.0 -vendor libro-fpga.com -library libro -module_name suma_ventana_sv_0
set_property -dict [list CONFIG.s_axi {M_AXI_HPM0_FPD}] [get_ips suma_ventana_sv_0]

# Apply SmartConnect automation and connect signals
apply_bd_automation -rule xilinx.com:bd_rule:smartconnect -config {make_tristate "1"} [get_bd_intf_pins sc_0/S00_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Clk_master {auto} Clk_slave {/zynq_ultra_ps_e_0/pl_clk0} Master_address_width {32} Slave_address_width {32}} [get_bd_intf_pins suma_ventana_sv_0/s_axi]

# Create axi_dma and connect to suma_ventana_sv_0
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name axi_dma_0
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {32} CONFIG.M_AXIS_MM2S_DATA_WIDTH {32}] [get_ips axi_dma_0]
connect_bd_intf_net -intf_net M_AXIS_MM2S [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins suma_ventana_sv_0/m_axis_y]
connect_bd_intf_net -intf_net S_AXIS_S2MM [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM] [get_bd_intf_pins suma_ventana_sv_0/s_axis_x]
connect_bd_intf_net -intf_net S_AXI_LITE [get_bd_intf_pins axi_dma_0/S_AXI_LITE] [get_bd_intf_pins sc_0/M00_AXI]

# Connect interrupts and validate
create_bd_pin -dir O -type interrupt interrupt_out
create_bd_pin -dir I -name aclk [get_bd_cells zynq_ultra_ps_e_0]
create_bd_pin -dir I -name aresetn [get_bd_cells zynq_ultra_ps_e_0]
create_bd_pin -dir I -name peripheral_aresetn [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_net -net interrupt_out [get_bd_pins axi_dma_0/interrupt]
assign_bd_address /axi_dma_0/M_AXI_MM2S
validate_bd_design

# Load IP from repository and apply changes
read_ip ${repo_ip}/suma_ventana_sv_axi.xci
update_compile_order -fileset sources_1

save_project
