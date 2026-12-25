puts "Loading IP core repository..."
set ip_repo [file normalize [get_property IP_REPO [current_project]]]
ipx::package_project -root_dir ${ip_repo}/libro-fpga/libro/conmutador_axi/1.0 -vendor libro-fpga.com -library libro -version 1.0 -import_files

# Open or create a new project
if {[llength [get_projects]] == 0} {
    create_project my_PROJECT ./my_PROJECT -part xck26-sfvc784-2LV-c
}

open_project my_PROJECT
set_top zynq_ultra_ps_e_0

puts "Configuring Zynq UltraPS E..."
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]
set_param general.maxThreads 4
create_bd_design zynq_ultra_ps_e_0
apply_board_preset -board_part xilinx.com:kv260_som:part0:1.4

puts "Creating M_AXI_HPM0_FPD interface..."
create_bd_port -dir I -type axi -width 32 M_AXI_HPM0_FPD

puts "Configuring PS clock and reset..."
set_property clock_name pl_clk0 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
set_property clock_period 10.0 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
create_bd_pin -dir O -from 0 -to 0 ps_resetn
create_bd_port -dir I -name aclk -type clk -clock pl_clk0

puts "Creating AXI SmartConnect for libro-fpga:libro:conmutador_axi..."
create_bd_cell -type ip -vlnv libro-fpga.com:libro:conmutador_axi:1.0 conmutador_axi_0
set_property S_AXI zynq_ultra_ps_e_0/S_AXI_HP0_FPD [get_bd_cells conmutador_axi_0]
set_property aclk zynq_ultra_ps_e_0/pl_clk0 [get_bd_pins conmutador_axi_0/aclk]
set_property aresetn ps_resetn [get_bd_pins conmutador_axi_0/aresetn]

puts "Creating AXI DMA instances..."
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_1

set_property MM2S_DWIDTH 16 [get_bd_cells axi_dma_0]
set_property S2MM_DWIDTH 16 [get_bd_cells axi_dma_1]

create_bd_port -dir O s_axis_x0
create_bd_port -dir O s_axis_x1
create_bd_port -dir I m_axis_y0
create_bd_port -dir I m_axis_y1

connect_bd_intf_net [get_bd_intf_pins axi_dma_0/mm2s_s_AXIS] [get_bd_intf_ports s_axis_x0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_1/s2mm_m_AXIS] [get_bd_intf_ports m_axis_y1]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/m2s_M_AXI] [get_bd_intf_pins conmutador_axi_0/S2MM_ASI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_1/s2mm_M_AXI] [get_bd_intf_pins conmutador_axi_0/MM2S_ASI]

puts "Connecting S_AXIS_X2 and S_AXIS_X3 to external ports..."
create_bd_port -dir I s_axis_x2
create_bd_port -dir I s_axis_x3

connect_bd_intf_net [get_bd_intf_pins axi_dma_1/m2s_M_AXI] [get_bd_intf_ports m_axis_y0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/s2mm_M_AXI] [get_bd_intf_ports m_axis_y1]

puts "Connecting DMA masters to S_AXI_HP0_FPD..."
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect interconnect_0
set_property S_AXI zynq_ultra_ps_e_0/S_AXI_HP0_FPD [get_bd_cells interconnect_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] [get_bd_intf_pins interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_1/M_AXIS_S2MM] [get_bd_intf_pins interconnect_0/M00_AXI]

puts "Connecting DMA interrupts to pl_ps_irq0..."
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xl_concat_0
set_property C_NPORTS 4 [get_bd_cells xl_concat_0]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/irq] [get_bd_intf_pins xl_concat_0/dout[0]]
connect_bd_intf_net [get_bd_intf_pins axi_dma_1/irq] [get_bd_intf_pins xl_concat_0/din2]

connect_bd_intf_net [get_bd_intf_pins xl_concat_0/dout] [get_bd_intf_pins zynq_ultra_ps_e_0/pl_ps_irq0]

puts "Validating the design..."
validate_bd_design
