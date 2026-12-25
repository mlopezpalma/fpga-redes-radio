set_param general.maxThreads 4

set ip_repo_dir [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project kv260 ${output_dir} -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog

# Create Zynq Ultra PS E with version 3.5
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PSU_VERSION "1.4" CONFIG.PCW_PL_NUM_LPDMA "1" CONFIG.PCW_USE_M_AXI_HPM0_FPD {1} CONFIG.M_AXI_HPM0_FPD_DATA_WIDTH.VALUE_SRC USER CONFIG.M_AXI_HPM0_FPD_DATA_WIDTH.VALUE 32 CONFIG.PCW_USER Clocking_Frequency_0 100000000 CONFIG.PCW_PL_ENABLE_PERIPHERAL PL_PERIPH_AU {pl_ps_irq0} ] [get_bd_cells zynq_ultra_ps_e_0]

# Create proc_sys_reset
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 reset_0

# Create SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 SC_0
set_property -dict [list CONFIG.NUM_SI 1 CONFIG.NUM_MI 2] [get_bd_cells SC_0]

# Add IP Core for suma_ventana_sv_axi
apply_ip_instance libro-fpga:libro:suma_ventana_sv_axi:1.0 suma_ventana_sv_0
set_property S_AXI zynq_ultra_ps_e_0/M_AXI_HPM0_FPD [get_bd_cells suma_ventana_sv_0]

# Apply BD Automation for SmartConnect
apply_bd_automation -rule xilinx.com:bd_rule:smartconnect -config {make_external "No" create_single_port "1" master_or_slave "Master" auto_projection_type "Auto" } [get_bd_intf_pins SC_0/S00_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:smartconnect -config {make_external "Yes" create_single_port "0" master_or_slave "Slave" auto_projection_type "Auto" } [get_bd_intf_pins suma_ventana_sv_0/M_AXI]

# Create axi_dma
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 dma_0
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH.VALUE_SRC USER CONFIG.S_AXIS_DATA_WIDTH.VALUE 32 CONFIG.M_AXIS_MM2S_DATA_WIDTH.VALUE_SRC USER CONFIG.M_AXIS_MM2S_DATA_WIDTH.VALUE 32] [get_bd_cells dma_0]
assign_bd_address [get_bd_addr_segs {SC_0/S00_AXI/Reg} -of_objects [get_bd_pins suma_ventana_sv_0/M_AXI]]
connect_bd_intf_net [get_bd_intf_pins SC_0/S00_AXI] [get_bd_intf_pins dma_0/S_AXIL_INSTR]
create_bd_pin -dir O -type ap_axis aclk
create_bd_pin -dir O -type ap_rst aresetn
create_bd_pin -dir I -type ap_rst peripheral_aresetn
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins aclk]
connect_bd_net [get_bd_pins reset_0/peripheral_aresetn] [get_bd_pins peripheral_aresetn]

# Connect axi_dma to suma_ventana_sv_0
create_bd_pin -dir O -type ap_axis s_axis_x
create_bd_pin -dir O -type ap_axis m_axis_y
connect_bd_intf_net [get_bd_intf_pins dma_0/M_AXIS_MM2S] [get_bd_intf_pins suma_ventana_sv_0/s_axis_x]
connect_bd_intf_net [get_bd_intf_pins suma_ventana_sv_0/m_axis_y] [get_bd_intf_pins dma_0/S_AXIS_S2MM]

# Connect axi_dma to SmartConnect
create_bd_pin -dir O -type ap_axi_lite s_axilite
connect_bd_intf_net [get_bd_intf_pins SC_0/M01_AXI] [get_bd_intf_pins dma_0/S_AXIL_INSTR]
create_bd_pin -dir I -type ap_rst pl_ps_irq0
create_bd_pin -dir O -type ap_rst dma_irq
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat_0
add_interconnect -address_width 4 -port_name_in {SC_0/M01_AXI/dma_0/S_AXIL_INSTR/dma_0/INTERRUPT} -port_name_out pl_ps_irq0 [get_bd_pins concat_0/in_0]

# Validate the design and save the project
validate_bd_design
save_project
