set_param general.maxThreads 4

create_project -force kv260_system kv260_system -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]/libro-fpga/libro/captura_dvp_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/ecualizacion_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/convolucion_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/morfologia_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/centroide_axi/1.0.xci

set_property BOARD_PART xilinx.com:kv260_som:part0:1.4 [current_project]

update_compile_order -fileset sources_1

create_bd_design "design_1"

# IP instances
set clk [get_bd_pins / design_1/pl_clk0]
set rst [get_bd_pins / design_1/pl_resetn0]
set ps_rst [get_bd_pins / design_1/pl_ps_reset0]

set captura_dvp [get_bd_cells / design_1/captura_dvp_axi_inst]
set ecualizacion [get_bd_cells / design_1/ecualizacion_axi_inst]
set convolucion [get_bd_cells / design_1/convolucion_axi_inst]
set morfologia1 [get_bd_cells / design_1/morfologia_axi_inst1]
set morfologia2 [get_bd_cells / design_1/morfologia_axi_inst2]
set centroide [get_bd_cells / design_1/centroide_axi_inst]

# Connect signals
connect_bd_intf_net -intf_net s00_axis_y [get_bd_intf_pins captura_dvp/s00_axis] [get_bd_intf_pins axis_data_fifo/m_axis]
connect_bd_intf_net -intf_net m00_axis_x [get_bd_intf_pins ecualizacion/m00_axis] [get_bd_intf_pins axis_data_fifo/s_axis]
connect_bd_intf_net -intf_net s00_axis_x [get_bd_intf_pins convolucion/s00_axis] [get_bd_intf_pins axis_data_fifo_1/m_axis]
connect_bd_intf_net -intf_net m00_axis_y [get_bd_intf_pins morfologia1/m00_axis] [get_bd_intf_pins axis_data_fifo_2/m_axis]
connect_bd_intf_net -intf_net s00_axis_x [get_bd_intf_pins morfologia2/s00_axis] [get_bd_intf_pins axis_data_fifo_3/m_axis]
connect_bd_intf_net -intf_net m00_axis_y [get_bd_intf_pins centroide/m00_axis] [get_bd_intf_pins axis_data_fifo_4/m_axis]

# AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 design_1/axi_interconnect

set_property C_NUM_SI 5 [get_bd_cells design_1/axi_interconnect]
set_property C_NUM_MI 1 [get_bd_cells design_1/axi_interconnect]

connect_bd_intf_net -intf_net s00_axi [get_bd_intf_pins captura_dvp/s00_axi] [get_bd_intf_pins design_1/axi_interconnect/S00_AXI]
connect_bd_intf_net -intf_net m00_axi [get_bd_intf_pins ecualizacion/m00_axi] [get_bd_intf_pins design_1/axi_interconnect/M00_AXI]
connect_bd_intf_net -intf_net s01_axi [get_bd_intf_pins convolucion/s01_axi] [get_bd_intf_pins design_1/axi_interconnect/S01_AXI]
connect_bd_intf_net -intf_net m01_axi [get_bd_intf_pins morfologia1/m01_axi] [get_bd_intf_pins design_1/axi_interconnect/M01_AXI]
connect_bd_intf_net -intf_net s02_axi [get_bd_intf_pins morfologia2/s02_axi] [get_bd_intf_pins design_1/axi_interconnect/S02_AXI]
connect_bd_intf_net -intf_net m02_axi [get_bd_intf_pins centroide/m02_axi] [get_bd_intf_pins design_1/axi_interconnect/M02_AXI]

# Processor System
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 design_1/pl_ps7

set_property CONFIG.PSU_VERSION 1 [get_bd_cells design_1/pl_ps7]
set_property CONFIG.PCW_USE_M_AXI_GP0 0 [get_bd_cells design_1/pl_ps7]
set_property CONFIG.PCW_USE_S_AXI_GP0 1 [get_bd_cells design_1/pl_ps7]
set_property CONFIG.PCW_USE_S_AXI_HP0 1 [get_bd_cells design_1/pl_ps7]
set_property CONFIG.PCW_USE_M_AXI_HP0 0 [get_bd_cells design_1/pl_ps7]

connect_bd_intf_net -intf_net s00_axi_hp0 [get_bd_intf_pins design_1/pl_ps7/S_AXI_HP0] [get_bd_intf_pins design_1/axi_interconnect/M03_AXI]
set_property PREFER_NEOCORE false [get_bd_intf_pins design_1/pl_ps7/S_AXI_HP0]

# AXI SmartConnect to Processor System
connect_bd_intf_net -intf_net m03_axi_hp0 [get_bd_intf_pins design_1/axi_interconnect/M03_AXI] [get_bd_intf_pins design_1/pl_ps7/S_AXI_HP0]

# IRQs concatenation
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 design_1/xlconcat

set_property C_IN_WIDTH 2 [get_bd_cells design_1/xlconcat]
connect_bd_intf_net -intf_net s00_axi_intr [get_bd_intf_pins ecualizacion/s00_axi_intr] [get_bd_intf_pins design_1/xlconcat/In0]
connect_bd_intf_net -intf_net m02_axi_intr [get_bd_intf_pins centroide/m02_axi_intr] [get_bd_intf_pins design_1/xlconcat/In1]

# Processor System Reset
connect_bd_net -net s00_aresetn [get_bd_pins design_1/pl_resetn0] [get_bd_pins design_1/pl_ps7/mb_debug_sys_rst]
connect_bd_net -net s00_aclk [get_bd_pins design_1/pl_clk0] [get_bd_pins design_1/pl_ps7/ps7_pl_clk0]

# AXI SmartConnect to Processor System
connect_bd_intf_net -intf_net m03_axi_hp0 [get_bd_intf_pins design_1/pl_ps7/M_AXI_HP0] [get_bd_intf_pins design_1/axi_interconnect/S03_AXI]
set_property PREFER_NEOCORE false [get_bd_intf_pins design_1/pl_ps7/M_AXI_HP0]

# Connect conduit signals
create_bd_pin -dir O -from 1 -to 0 -name interrupt_out [get_bd_cells design_1/xlconcat]
make_bd_pins_external [get_bd_pins interrupt_out]
make_bd_pins_external [get_bd_pins s00_aclk]
make_bd_pins_external [get_bd_pins s00_aresetn]

# Validate and assign addresses
validate_bd_design

foreach ip {captura_dvp ecualizacion convolucion morfologia1 morfologia2 centroide} {
    set_property CONFIG.address_block_type MIO [get_bd_cells $ip]
}

assign_bd_address -offset 0x40000000 -range 8MB -name "M_AXI_HPM0_FPD" -desc "M_AXI_HPM0_FPD" -addrwidth 32 [get_bd_addr_segs /design_1/M_AXI_HPM0_FPD]

# External interfaces
make_bd_intf_pins_external [get_bd_intf_pins s00_axis_y]
make_bd_intf_pins_external [get_bd_intf_pins m00_axis_x]
make_bd_intf_pins_external [get_bd_intf_pins s00_axis_x]
make_bd_intf_pins_external [get_bd_intf_pins m00_axis_y]
make_bd_intf_pins_external [get_bd_intf_pins s00_axis_x]
make_bd_intf_pins_external [get_bd_intf_pins m00_axis_y]
make_bd_intf_pins_external [get_bd_intf_pins s00_axis_x]

# Set clock properties
set_property -dict [list CONFIG.clk0_fperiod 41.667ns] [get_bd_pins design_1/pl_clk0]
set_property -dict [list CONFIG.clk0_fperiod 25.000ns] [get_bd_pins design_1/s00_aclk]

# Validate and close project
validate_bd_design

close_project
