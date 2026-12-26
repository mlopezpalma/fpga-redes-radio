set_param general.maxThreads 4
create_project kv260_dnn kv260_dnn -part xck26-sfvc784-2LV-c
add_files [glob ip/*] -norecurse

# Create Zynq UltraPS Subsystem with preset for KV260 board
create_bd_design zynq_ultra_ps_subsystem_0
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_bd_design]

# Set clock and interrupt properties
set_property -dict [list CONFIG.PL_PS_CLK {100000000} CONFIG.M_AXI_HPM0_FPD_ADDR_WIDTH.VALUE_SRC USER] [get_bd_cells zynq_ultra_ps_subsystem_0]
create_bd_pin [list -name interrupt -type intr -dir O]

# Create proc_sys_reset
create_ip -name proc_sys_reset -version 5.0 -library ip
set_property name ps_reset [current_ip_instance]
create_bd_cell -type ip -ip [get_ips ps_reset]
connect_bd_net [get_bd_pins zynq_ultra_ps_subsystem_0/S_AXI_HP0/arstn] [get_bd_pins ps_reset/slowest_sync_clk]

# Create smartconnect
create_ip -name smartconnect -version 3.1 -library ip
set_property name smartconnect_0 [current_ip_instance]
create_bd_cell -type ip -ip [get_ips smartconnect_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_subsystem_0/S_AXI_HP0/arstn] [get_bd_pins smartconnect_0/ACLK]

# Create CNN IP
create_ip -name cnn_axi -version 1.0 -library libro-fpga
set_property name cnn_axi [current_ip_instance]
create_bd_cell -type ip -ip [get_ips cnn_axi]
set_property CONFIG.s_axis_pix_data_width.VALUE_SRC USER [get_ips cnn_axi]
set_property CONFIG.s_axis_pix_data_width {8} [get_ips cnn_axi]
set_property CONFIG.m_axis_car_data_width.VALUE_SRC USER [get_ips cnn_axi]
set_property CONFIG.m_axis_car_data_width {64} [get_ips cnn_axi]

# Create DMA IP
create_ip -name axi_dma -version 7.1 -library ip
set_property name axi_dma_0 [current_ip_instance]
create_bd_cell -type ip -ip [get_ips axi_dma_0]
set_property CONFIG.M_AXIS_DATA.TDATA_NUM_BYTES.VALUE_SRC USER [get_ips axi_dma_0]
set_property CONFIG.M_AXIS_DATA.TDATA_NUM_BYTES {1} [get_ips axi_dma_0]
set_property CONFIG.S_AXIS_MM2S.TDATA_NUM_BYTES.VALUE_SRC USER [get_ips axi_dma_0]
set_property CONFIG.S_AXIS_MM2S.TDATA_NUM_BYTES {1} [get_ips axi_dma_0]

# Create axis_subset_converter
create_ip -name axis_subset_converter -version 1.1 -library ip
set_property name subset_converter_0 [current_ip_instance]
create_bd_cell -type ip -ip [get_ips subset_converter_0]
set_property CONFIG.TDATA_NUM_BYTES.VALUE_SRC USER [get_ips subset_converter_0]
set_property CONFIG.TDATA_NUM_BYTES {8} [get_ips subset_converter_0]

# Connect DMA and CNN
connect_bd_intf_net [get_bd_intf_pins cnn_axi/s_axis_pix] [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_D2S] [get_bd_intf_pins subset_converter_0/s_axis_in_tdata]
connect_bd_net [get_bd_pins subset_converter_0/m_axis_out_tuser] [get_bd_pins cnn_axi/m_axis_car_tuser]

# Connect smartconnect to slaves
create_bd_port -dir O -from 31 -to 0 m_axi_hp0_fpd_addr
create_bd_port -dir O -from 3 -to 0 m_axi_hp0_fpd_prot
create_bd_port -dir O -from 3 -to 0 m_axi_hp0_fpd_user
create_bd_port -dir O -from 15 -to 0 m_axi_hp0_fpd_wdata
create_bd_port -dir I -from 15 -to 0 m_axi_hp0_fpd_wstrb
create_bd_port -dir I m_axi_hp0_fpd_rready
create_bd_port -dir O m_axi_hp0_fpd_bresp
create_bd_port -dir O -from 31 -to 0 m_axi_hp0_fpd_rdata
create_bd_port -dir I -from 31 -to 0 m_axi_hp0_fpd_araddr
create_bd_port -dir I -from 3 -to 0 m_axi_hp0_fpd_arprot
create_bd_port -dir I -from 3 -to 0 m_axi_hp0_fpd_aruser
create_bd_port -dir O m_axi_hp0_fpd_arvalid
create_bd_port -dir I m_axi_hp0_fpd_arready
create_bd_port -dir O m_axi_hp0_fpd_rvalid
create_bd_port -dir I -from 31 -to 0 m_axi_hp0_fpd_ruser

# Connect DMA to smartconnect
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_MM2S] [get_bd_intf_pins smartconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXI_S2MM] [get_bd_intf_pins smartconnect_0/M00_AXI]

# Connect interrupts
create_bd_port -dir O pl_ps_irq0
create_bd_pin [list -name interrupt -type intr -dir O]
assign_bd_address [get_bd_addr_segs {zynq_ultra_ps_subsystem_0 axi_interconnect_0} -range 32 -offset 0x40000000]

# Validate design
validate_bd_design

# Run ip_vivado.py validation tool
exec python3 ./tools/ip_vivado.py validate_bd_design
