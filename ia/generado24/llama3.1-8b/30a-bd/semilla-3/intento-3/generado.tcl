set_param general.maxThreads 4

create_project -name kv260_design -part xck26-sfvc784-2LV-c -force

# Crear un nuevo diseño de bloques vacío
create_bd_design -name kv260_som_design

apply_bd_automation -filter CLK -param "clk_name pl_clk0" -view_pin Std -library xilinx.com -ipname auto_clk_wiz
apply_bd_automation -filter RESET -param "reset_name peripheral_aresetn" -view_pin Std -library xilinx.com -ipname auto_reset_wiz

create_bd_cell -type ip -vlnv libro-fpga:libro:i2s_axi:1.0 -args {MAESTRO_I2S 30 CONDUIT_BCLK sd_bclk CONDUIT_LRCK sd_lrck CONDUIT_SD_OUT sd_out CONDUIT_SD_IN sd_in S_AXIS_TX s_axis_tx M_AXIS_RX m_axis_rx PAR_ESTEREO true PARIZQUIERDO false} i2s_axi_0
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:3.0 axi_smartconnect_0
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

connect_bd_net [get_bd_pins i2s_axi_0/irq] [get_bd_pins xlconcat_0/in1]
connect_bd_net [get_bd_pins axi_dma_7/S_AXIS_S2MM] [get_bd_pins i2s_axi_0/m_axis_rx]
connect_bd_net [get_bd_pins axi_dma_7/M_AXIS_MM2S] [get_bd_pins i2s_axi_0/s_axis_tx]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_7
set_property -dict [list CONFIG.M_AXI_HP0_DATA_WIDTH {32} CONFIG.S_AXIS_S2MM_DATA_WIDTH {48}] [get_bd_cells axi_dma_7]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

connect_bd_net [get_bd_pins i2s_axi_0/irq] [get_bd_pins xlconcat_0/in1]
connect_bd_net [get_bd_pins axi_dma_7/IRQ] [get_bd_pins xlconcat_0/in2]

create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:2.1 xlconstant_0
set_property -dict [list CONFIG.CONST_VAL {100}] [get_bd_cells xlconstant_0]
connect_bd_net [get_bd_pins i2s_axi_0/pl_clk0] [get_bd_pins xlconstant_0/clk]

create_bd_cell -type ip -vlnv libro-fpga:libro:i2s_axi:1.0 -args {MAESTRO_I2S 30 CONDUIT_BCLK sd_bclk CONDUIT_LRCK sd_lrck CONDUIT_SD_OUT sd_out CONDUIT_SD_IN sd_in S_AXIS_TX s_axis_tx M_AXIS_RX m_axis_rx PAR_ESTEREO true PARIZQUIERDO false} i2s_axi_1
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:3.0 axi_smartconnect_1

connect_bd_net [get_bd_pins i2s_axi_1/irq] [get_bd_pins xlconcat_0/in3]

assign_bd_address -interface m_axi -name M_AXI_HPM0_FPD [get_bd_cells i2s_axi_0]
assign_bd_address -interface s_axi -name S_AXI_HP0_FPD [get_bd_cells axi_dma_7]

validate_bd_design
save_bd_design

close_project
