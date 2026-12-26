set_param general.maxThreads 4

# Abrir proyecto (si no existe, crea uno nuevo)
create_project -name design_1 -force -directory ./design_1

# Crear diseño
open_bd_design ./design_1/design_1.bd

# Crear PS con preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:0.2 zynq_ultra_ps_e_0
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {32} \
                    CONFIG.PS_S_AXI_AWUSER_WIDTH {0} \
                    CONFIG.PS_S_AXI_ARUSER_WIDTH {0} \
                    CONFIG.PS_S_AXI_RDATA_WIDTH {64} \
                    CONFIG.PS_S_AXI_AWADDR_WIDTH {40} \
                    CONFIG.PS_S_AXI_WSTRB_WIDTH {8} \
                    CONFIG.PS_S_AXI_BRESP_WIDTH {2} \
                    CONFIG.PS_S_AXI_ARUSER_WIDTH {0} \
                    CONFIG.PS_S_AXI_RRESP_WIDTH {2} \
                    CONFIG.PS_S_AXI_AWPROT {1} \
                    CONFIG.PS_S_AXI_WPROT {1} \
                    CONFIG.PS_S_AXI_BPROT {1} \
                    CONFIG.PS_S_AXI_ARPROT {1} \
                    CONFIG.PS_S_AXI_RPROT {1}] zynq_ultra_ps_e_0

# Crear AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.0 axi_smartconnect_0
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {32} \
                    CONFIG.M_AXI_ID_WIDTH {1}] axi_smartconnect_0

# Crear Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:ps_reset_polarity:1.13 ps_reset_polarity_0
set_property -dict [list CONFIG.POLARITY {0}] ps_reset_polarity_0

# Crear IP libro-fpga:libro:sobel_axi:1.0
create_bd_cell -type ip -vlnv libro-fpga:libro:sobel_axi:1.0 sobel_axi_0 \
    -repository /path/to/repo/libro-fpga

# Crear AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property -dict [list CONFIG.S_AXIS_DATA_WIDTH {8} \
                    CONFIG.M_AXIS_DATA_WIDTH {8}] axi_dma_0

# Crear xlconcat para interrupciones del DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Conectar componentes
connect_bd_net -net pl_clk0 [get_bd_pins zynq_ultra_ps_e_0/PL_CLK0]
connect_bd_net -net peripheral_aresetn [get_bd_pins zynq_ultra_ps_e_0/peripheral_aresetn]

connect_bd_net -net M_AXI_HPM0_FPD_ACLK [get_bd_pins sobel_axi_0/M_AXI_HPM0_FPD_ACLK]
connect_bd_net -net M_AXI_HPM0_FPD_AMOERROR [get_bd_pins sobel_axi_0/M_AXI_HPM0_FPD_AMOERROR]

connect_bd_net -net S_AXI_HP0_FPD_ACLK [get_bd_pins axi_smartconnect_0/S_AXI_HP0_FPD_ACLK]
connect_bd_net -net S_AXI_HP0_FPD_AMOERROR [get_bd_pins axi_smartconnect_0/S_AXI_HP0_FPD_AMOERROR]

connect_bd_net -net M_AXIS_MM2S_TDATA [get_bd_pins axi_dma_0/M_AXIS_MM2S_TDATA]
connect_bd_net -net S_AXIS_S2MM_TDATA [get_bd_pins axi_dma_0/S_AXIS_S2MM_TDATA]

# Asignar direcciones
assign_bd_address -interface m_axi -offset 0x00000000 -range 0x10000000 M_AXI_HPM0_FPD

# Validar diseño
validate_bd_design -design design_1
