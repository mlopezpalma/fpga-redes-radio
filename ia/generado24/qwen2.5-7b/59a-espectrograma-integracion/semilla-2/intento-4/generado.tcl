# Crear y abrir un nuevo proyecto
create_project my_project ./my_project -part xck26-sfvc784-2LV-c

# Abrir el block design
current_bd_design [create_bd_design bd]

set_param general.maxThreads 4
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property preset {kv260_som} [get_bd_cells zynq_ultra_ps_e_0]
create_bd_pin -dir O -type axi4 -from 31 -to 0 s_axi_peri [get_bd_cells zynq_ultra_ps_e_0]
set_property clock_name pl_clk0 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
set_property clock_period 10.0 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
create_bd_pin -dir O -type axi4 -from 31 -to 0 m_axi_hpm0_fpd [get_bd_cells zynq_ultra_ps_e_0]
create_bd_pin -dir O -type interrupt pl_ps_irq0 [get_bd_cells zynq_ultra_ps_e_0]
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 sc_0
create_bd_cell -type ip -vlnv libro-fpga:libro:espectrograma_axi:1.0 espectrograma_axi_0
set_property S_AXIS_X_DATA_WIDTH 16 [get_bd_intf_pins espectrograma_axi_0/S_AXIS_X]
create_bd_cell -type ip -vlnv libro-fpga:libro:palabras_axi:1.0 palabras_axi_0
set_property S_AXIS_ESP_DATA_WIDTH 64 [get_bd_intf_pins palabras_axi_0/S_AXIS_ESP]
set_property M_AXIS_C_DATA_WIDTH 40 [get_bd_intf_pins palabras_axi_0/M_AXIS_C]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:2.1 dwidth_converter_0
connect_bd_intf_net [get_bd_intf_pins espectrograma_axi_0/M AXIS_L] [get_bd_intf_pins dwidth_converter_0/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins palabras_axi_0/S_AXIS_ESP] [get_bd_intf_pins dwidth_converter_0/M_AXIS]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:6.2 axi_dma_0
set_property MM2S_DATA_WIDTH 16 [get_bd_intf_pins axi_dma_0/s_axis_mm2s]
set_property S2MM_DATA_WIDTH 64 [get_bd_intf_pins axi_dma_0/m_axis_s2mm]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:2.1 subset_converter_0
connect_bd_intf_net [get_bd_intf_pins dwidth_converter_0/M_AXIS] [get_bd_intf_pins subset_converter_0/S_AXIS]
set_property TDATA_NUM_BYTES 5 [get_bd_intf_pins subset_converter_0/S_AXIS]
set_property TDATA_NUM_BYTES 8 [get_bd_intf_pins subset_converter_0/M_AXIS]
connect_bd_intf_net [get_bd_intf_pins subset_converter_0/M_AXIS] [get_bd_intf_pins axi_dma_0/s_axis_mm2s]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/m_axis_s2mm] [get_bd_intf_pins subset_converter_0/S_AXIS]
create_bd_pin -dir O -type axi4 -from 31 -to 0 M_AXI_MM2S [get_bd_cells axi_dma_0]
create_bd_pin -dir O -type axi4 -from 31 -to 0 M_AXI_S2MM [get_bd_cells axi_dma_0]
create_bd_pin -dir O -type hp0_fpd -from 31 -to 0 S_AXI_HP0_FPD [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_addr [get_bd_pins espectrograma_axi_0/M AXI_LITE] [get_bd_pins axi_dma_0/mm2s_axi]
connect_bd_addr [get_bd_pins axi_dma_0/s2mm_axi] [get_bd_pins palabras_axi_0/S_AXI_LITE]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xl_concat_0
connect_bd_intf_net [get_bd_pins espectrograma_axi_0/pl_reset_out_n] [get_bd_pins rst_0/peripheral_aresetn]
connect_bd_intf_net [get_bd_pins palabras_axi_0/pl_reset_out_n] [get_bd_pins rst_0/peripheral_aresetn]
connect_bd_intf_net [get_bd_pins axi_dma_0/axis_s2mm_tvalid] [get_bd_pins xl_concat_0/in0]
connect_bd_intf_net [get_bd_pins axi_dma_0/axis_mm2s_tready] [get_bd_pins xl_concat_0/in1]
connect_bd_intf_net [get_bd_pins xl_concat_0/out0] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]
validate_bd_design
