set_param general.maxThreads 4
create_project kv260_dvi_patron . -part xck26-sfvc784-2LV-c
read_ip [lindex $argv 0]
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]
update_compile_order -fileset sources_1

create_bd_design "design_1"
set_property preset_vivado_preset KV260_Preset [get_files -all -norecurse design_1.bd]

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.4 ps
set_property -dict [list CONFIG.PCW_USE_M_AXI_HPM0_FPD {1} CONFIG.PCW_HPS_M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE {32}] [get_bd_cells ps]
create_bd_port -dir O -type rst hps_rst_out
apply_bd_automation -rule xilinx.com:bd_templ:processor:1.0 -config {processor_type "zynq_ultra_ps_e" processor_ip_name "ps"} [get_bd_cells ps]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc
create_bd_port -dir O -type axi4 s_axi_sc_in
create_bd_port -dir I -type axi4 m_axi_sc_out
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.S00_AXI_HAS_REGSLICE {0}] [get_bd_cells sc]

create_bd_cell -type ip -vlnv libro-fpga:libro:dvi_patron_axi:1.0 dvi_patron
set_property -dict [list CONFIG.AXI4LITESLAVE {m_axi_sc_out} CONFIG.AXI4MASTER {s_axi_sc_in}] [get_bd_cells dvi_patron]

create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz
set_property -dict [list CONFIG.CLKIN1_PERIOD 10 CONFIG.USE_RESET {true} CONFIG.RESET_NAME "hps_rst_out" CONFIG.PRIM_IN_FREQ 100.000] [get_bd_cells clk_wiz]
create_bd_port -dir O -type clk pixel_clk
set_property -dict [list CONFIG.CLKOUT1_REQUESTED_OUT_FREQ 25.175] [get_bd_cells clk_wiz]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_quad_spi:3.2 spi0
set_property -dict [list CONFIG.POLARITY {Active Low} CONFIG.CPHA {Active on First Edge}] [get_bd_cells spi0]
set_property -dict [list CONFIG.CLK_IN1_NAME "pixel_clk" CONFIG.CLK_IN1_FREQ 25.175] [get_bd_cells spi0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_quad_spi:3.2 spi1
set_property -dict [list CONFIG.POLARITY {Active Low} CONFIG.CPHA {Active on First Edge}] [get_bd_cells spi1]
set_property -dict [list CONFIG.CLK_IN1_NAME "pixel_clk" CONFIG.CLK_IN1_FREQ 25.175] [get_bd_cells spi1]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_quad_spi:3.2 spi2
set_property -dict [list CONFIG.POLARITY {Active Low} CONFIG.CPHA {Active on First Edge}] [get_bd_cells spi2]
set_property -dict [list CONFIG.CLK_IN1_NAME "pixel_clk" CONFIG.CLK_IN1_FREQ 25.175] [get_bd_cells spi2]

create_bd_pin -dir O -type rst pixel_rst_out
apply_bd_automation -rule xilinx.com:bd_templ:reset:processor:1.0 -config {processor_type "zynq_ultra_ps_e" processor_ip_name "ps"} [get_bd_pins pixel_rst_out]

connect_bd_net [get_bd_pins ps/PL_clk] [get_bd_pins pixel_clk]
connect_bd_net [get_bd_pins ps/PL_resetn] [get_bd_pins hps_rst_out]
connect_bd_net [get_bd_pins sc/S00_ACLK] [get_bd_pins pixel_clk]
connect_bd_net [get_bd_pins dvi_patron/s_axi_aclk] [get_bd_pins pixel_clk]

validate_bd_design
