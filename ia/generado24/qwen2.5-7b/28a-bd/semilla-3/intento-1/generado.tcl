set_param general.maxThreads 4
create_project kv260_fft_axi kv260_fft_axi -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]
create_bd_design "kv260_fft_axi"
create_bd_cell -type ip -vlnv xillinx.com:ip:zynq_ultra_ps_e:3.3 ps
set_property preset {KV260 SOM} [get_bd_cells ps]
create_bd_port -dir I -width 32 M_AXI_HPM0_FPD
create_bd_pin -dir O pl_clk0
set_property clock_period 10 [get_bd_pins pl_clk0]
apply_bd_automation -rule xilinx.com:bd_templ:processor:1.0 -config {Processor_Type {AXI SmartConnect} Master {S_AXI_HP0_FPD}} [get_bd_cells ps]
create_bd_cell -type ip -vlnv libro-fpga:libro:fft_axi:1.0 fft
set_property CONFIG.fft_size 4096 [get_bd_cells fft]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 dma
set_property -dict [list CONFIG.S_AXIS_TDATA_WIDTH {32} CONFIG.M_AXIS_TDATA_WIDTH {32} CONFIG.scatter_gather {0}] [get_bd_cells dma]
connect_bd_net [get_bd_pins pl_clk0] [get_bd_ports M_AXI_HPM0_FPD] [get_bd_pins fft/m_axi] [get_bd_pins dma/M_AXI]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 s_axis_x
create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 m_axis_y
connect_bd_intf_net [get_bd_intf_pins dma/s_AXIS.axis] [get_bd_intf_ports s_axis_x]
connect_bd_intf_net [get_bd_intf_pins dma/m_AXIS.axis] [get_bd_intf_ports m_axis_y]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc_hp
connect_bd_intf_net [get_bd_intf_pins ps/S_AXI_HP0_FPD] [get_bd_intf_pins sc_hp/Master_0]
connect_bd_intf_net [get_bd_intf_pins fft/s_axi_control] [get_bd_intf_pins sc_hp/Slave_0]
connect_bd_intf_net [get_bd_intf_pins dma/M_AXIS_CONTROL] [get_bd_intf_pins sc_hp/Slave_1]
create_bd_pin -dir O pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat
add_instance_concat_in [get_bd_cells concat] 0 [get_bd_pins fft/done]
add_instance_concat_in [get_bd_cells concat] 1 [get_bd_pins dma/interrupt]
connect_bd_net [get_bd_pins pl_clk0] [get_bd_pins ps/pl_clk0]
connect_bd_net [get_bd_pins peripheral_aresetn] [get_bd_pins ps/peripheral_aresetn]
connect_bd_net [get_bd_pins pl_ps_irq0] [get_bd_pins concat/dout]
validate_bd_design
