set_param general.maxThreads 4
create_project -force kv260_system kv260_system -part xck26-sfvc784-2LV-c

# Rutas correctas a las IP cores
read_ip [lindex $argv 0]/libro-fpga/libro/pdm_pcm_axi/1.0.srcs/sources_1/ip/pdm_pcm_axi.xci
read_ip [lindex $argv 0]/libro-fpga/libro/fir_axi/1.0.srcs/sources_1/ip/fir_axi.xci
read_ip [lindex $argv 0]/libro-fpga/libro/eco_axi/1.0.srcs/sources_1/ip/eco_axi.xci
read_ip [lindex $argv 0]/libro-fpga/libro/sonometro_axi/1.0.srcs/sources_1/ip/sonometro_axi.xci

set_bd [get_bd]
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 ps
set_property -dict [list CONFIG.PCW_FPGA_CK_IO {AFCLK} CONFIG.PCW_FPGA_M_AXI_NO_OF_LANES {4} CONFIG.PCW_PL011_UART_PERIPHERAL {1} CONFIG.PCW_PRESET_BANKS_DISABLE {1}] $ps

create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 ps_M_AXI_HPM0_FPD
set_property -dict [list CONFIG.FREQ_HZ {100000000}] $ps_M_AXI_HPM0_FPD

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat_irq
add_instance pdm_pcm_axi irq_0
add_instance eco_axi irq_1
set_property -dict [list CONFIG.NUM_PORTS {2}] $concat_irq
connect_bd_intf_net [get_bd_intf_pins ps/s_AXI_HP0] [get_bd_intf_pins ps/aximm_m00_mem]
connect_bd_intf_net [get_bd_intf_pins ps/aclk] [get_bd_intf_pins pdm_pcm_axi/aclk]
connect_bd_intf_net [get_bd_intf_pins ps/aresetn] [get_bd_intf_pins pdm_pcm_axi/aresetn_n]
connect_bd_intf_net [get_bd_intf_pins pdm_pcm_axi/m_axis_y] [get_bd_intf_pins concat_irq/In0]
connect_bd_intf_net [get_bd_intf_pins eco_axi/s_axi] [get_bd_intf_pins concat_irq/In1]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat_flows
add_instance pdm_pcm_axi m_axis_y_0
add_instance fir_axi s_axis_x_0
add_instance eco_axi s_axis_x_1
add_instance sonometro_axi s_axis_x_2
set_property -dict [list CONFIG.NUM_PORTS {3}] $concat_flows
connect_bd_intf_net [get_bd_intf_pins pdm_pcm_axi/m_axis_y] [get_bd_intf_pins concat_flows/In0]
connect_bd_intf_net [get_bd_intf_pins fir_axi/s_axis_x] [get_bd_intf_pins concat_flows/In1]
connect_bd_intf_net [get_bd_intf_pins eco_axi/s_axis_x] [get_bd_intf_pins concat_flows/In2]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect
add_instance ps axi_interconnect_0
set_property -dict [list CONFIG.NUM_SI {3} CONFIG.NUM_MI {1}] $axi_interconnect_0
connect_bd_intf_net [get_bd_intf_pins concat_flows/m_axis] [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins ps/M_AXI_HPM0_FPD] [get_bd_intf_pins axi_interconnect_0/M00_AXI]

create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 smartconnect
add_instance sc axi_sc_0
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {3}] $axi_sc_0
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_0/S00_AXI] [get_bd_intf_pins axi_sc_0/M00_AXI]
connect_bd_intf_net [get_bd_intf_pins ps/aximm_m00_mem] [get_bd_intf_pins axi_sc_0/S01_AXI]
connect_bd_intf_net [get_bd_intf_pins ps/aximm_m00_mem] [get_bd_intf_pins axi_sc_0/S02_AXI]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat_aclk
add_instance pdm_pcm_axi aclk_pdm_pcm_axi
add_instance fir_axi aclk_fir_axi
add_instance eco_axi aclk_eco_axi
set_property -dict [list CONFIG.NUM_PORTS {3}] $concat_aclk
connect_bd_intf_net [get_bd_intf_pins concat_aclk/In0] [get_bd_intf_pins pdm_pcm_axi/aclk]
connect_bd_intf_net [get_bd_intf_pins concat_aclk/In1] [get_bd_intf_pins fir_axi/aclk]
connect_bd_intf_net [get_bd_intf_pins concat_aclk/In2] [get_bd_intf_pins eco_axi/aclk]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat_aresten
add_instance pdm_pcm_axi aresten_pdm_pcm_axi
add_instance fir_axi aresten_fir_axi
add_instance eco_axi aresten_eco_axi
set_property -dict [list CONFIG.NUM_PORTS {3}] $concat_aresten
connect_bd_intf_net [get_bd_intf_pins concat_aresten/In0] [get_bd_intf_pins pdm_pcm_axi/aresetn_n]
connect_bd_intf_net [get_bd_intf_pins concat_aresten/In1] [get_bd_intf_pins fir_axi/aresetn_n]
connect_bd_intf_net [get_bd_intf_pins concat_aresten/In2] [get_bd_intf_pins eco_axi/aresetn_n]

make_bd_intf_pins_external $ps_M_AXI_HPM0_FPD
make_bd_intf_pins_external [get_bd_intf_pins ps/aclk]
make_bd_intf_pins_external [get_bd_intf_pins ps/aresetn]
make_bd_intf_pins_external [get_bd_intf_pins pdm_pcm_axi/pdm_clk]
make_bd_intf_pins_external [get_bd_intf_pins sonometro_axi/m_axis_nivel]

assign_bd_address -offset 0x40000000 -range 16777216 [get_bd_addr_segs ps/M_AXI_HPM0_FPD/Reg]
validate_bd_design

puts "Proyecto creado y validado correctamente."
