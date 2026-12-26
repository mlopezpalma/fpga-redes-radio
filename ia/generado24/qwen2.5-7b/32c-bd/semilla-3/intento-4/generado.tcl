set_param general.maxThreads 4

# Create project
create_project kv260_dvi_patron ./kv260_dvi_patron -part xck26-sfvc784-2LV-c

# Open design
open_bd_design [get_files -all kv260_dvi_patron.srcssynth_1esign_1]

# PS ZYNQ UltraScale+
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq
set_property preset {KV260 SOM} [get_bd_cells zynq]
set_property CONFIG.PSU_VERSION "1.4" [get_bd_cells zynq]
create_bd_pin -dir O -type axi4 -from 3 -to 0 m_axi_hpm0_fpd
create_bd_port -dir O -type clk pl_clk0

# AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc
set_property C_NUM_MI 1 [get_bd_cells sc]
set_property C_NUM_SI 8 [get_bd_cells sc]

# Processor System Reset
apply_bd_automation -rule xil_default_rst_automation -config {options Master} [get_bd_pins zynq/ps_reset_out]
apply_bd_automation -rule xilinx_zu_reduced_mem_init -config {addr_width [get_property CONFIG:min_addr_width [get_bd_pins sc/S00_AXI]]} [get_bd_intf_pins sc/S00_AXI]

# DVI Patron IP
set dvi_patron_ip_path $1
create_ip -vlnv libro-fpga:libro:dvi_patron_axi:1.0 dvi_patron
set_property CONFIG.MASTER_INTERFACE {SC_S00} [get_ips dvi_patron]
set_property CONFIG.STREAM_INTERFACE {tmds0 tmds1 tmds2} [get_ips dvi_patron]

# Clocking Wizard for Pixel Clock
create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_pixel
set_property C_CLKIN1_FREQ_HZ 100000000 [get_bd_cells clk_wiz_pixel]
set_property C_ADV_FEATURES {1} [get_bd_cells clk_wiz_pixel]
set_property C_FAMILY "kintex26" [get_bd_cells clk_wiz_pixel]
set_property C_CLKFBOUT_MULT_F 5.0 [get_bd_cells clk_wiz_pixel]
set_property C_OUT0_CENTER 131250000 [get_bd_cells clk_wiz_pixel]
set_property CONFIG.PRIMITIVE " pll_only" [get_bd_cells clk_wiz_pixel]
create_bd_pin -dir O -type clk pixel_clk
create_bd_pin -dir O -type rst pixel_rst
connect_bd_net [get_bd_pins pixel_clk] [get_bd_pins clk_wiz_pixel/clk_out1]
connect_bd_net [get_bd_pins pixel_rst] [get_bd_pins clk_wiz_pixel/locked]

# Connect DVI Patron to SmartConnect and assign address
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 dvi_patron_sc
set_property C_NUM_MI 3 [get_bd_cells dvi_patron_sc]
connect_bd_intf_net [get_bd_intf_pins sc/S00_AXI] [get_bd_intf_pins dvi_patron_sc/AXI_Lite]
connect_bd_intf_net [get_bd_pins dvi_patron/S_axi] [get_bd_pins dvi_patron_sc/M00_AXI]

# Connect DVI Patron to Pixel Clock Domain
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_clock_converter:2.1 axi_pixel_converter
set_property C_S axe_rst_in_type PERIPHERAL [get_bd_cells axi_pixel_converter]
connect_bd_intf_net [get_bd_intf_pins dvi_patron_sc/M01_AXI] [get_bd_intf_pins axi_pixel_converter/S_AXI]
connect_bd_intf_net [get_bd_pins pixel_clk] [get_bd_pins axi_pixel_converter/s_axi_aclk]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_clock_converter:2.1 axi_pixel_converter_tmds0
set_property C_S axe_rst_in_type PERIPHERAL [get_bd_cells axi_pixel_converter_tmds0]
connect_bd_intf_net [get_bd_pins dvi_patron/tmds0] [get_bd_pins axi_pixel_converter_tmds0/M_AXIS]
connect_bd_intf_net [get_bd_pins pixel_clk] [get_bd_pins axi_pixel_converter_tmds0/s_aclk]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_clock_converter:2.1 axi_pixel_converter_tmds1
set_property C_S axe_rst_in_type PERIPHERAL [get_bd_cells axi_pixel_converter_tmds1]
connect_bd_intf_net [get_bd_pins dvi_patron/tmds1] [get_bd_pins axi_pixel_converter_tmds1/M_AXIS]
connect_bd_intf_net [get_bd_pins pixel_clk] [get_bd_pins axi_pixel_converter_tmds1/s_aclk]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_clock_converter:2.1 axi_pixel_converter_tmds2
set_property C_S axe_rst_in_type PERIPHERAL [get_bd_cells axi_pixel_converter_tmds2]
connect_bd_intf_net [get_bd_pins dvi_patron/tmds2] [get_bd_pins axi_pixel_converter_tmds2/M_AXIS]
connect_bd_intf_net [get_bd_pins pixel_clk] [get_bd_pins axi_pixel_converter_tmds2/s_aclk]

# Connect TMDs to external pins
create_bd_pin -dir O -type apb3 tmds0_data_out
create_bd_pin -dir O -type apb3 tmds1_data_out
create_bd_pin -dir O -type apb3 tmds2_data_out
connect_bd_net [get_bd_pins tmds0_data_out] [get_bd_pins dvi_patron_sc/M02_AXI/araddr]
connect_bd_net [get_bd_pins tmds1_data_out] [get_bd_pins dvi_patron_sc/M02_AXI/araddr]
connect_bd_net [get_bd_pins tmds2_data_out] [get_bd_pins dvi_patron_sc/M02_AXI/araddr]

# Processor System Reset for Pixel Domain
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 pixel_rst
set_property C_EXT_RSTL "1" [get_bd_cells pixel_rst]
connect_bd_net [get_bd_pins pixel_rst/peripheral_aresetn] [get_bd_pins clk_wiz_pixel/locked]

# Assign address and validate design
assign_bd_address -offset 0x40000000 -range 0x10000000 -bus m_axi_hpm0_fpd -register -mem_base 0x40000000 [get_bd_addr_segs sc/S00_AXI]
validate_bd_design
