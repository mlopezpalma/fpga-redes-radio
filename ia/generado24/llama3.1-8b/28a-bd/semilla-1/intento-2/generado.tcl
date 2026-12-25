set_param general.maxThreads 4

# Crear un nuevo proyecto si no existe alguno abierto
if { [get_projects] == "" } {
    create_project -name myproject -path ./myproject
}

# Abrir un proyecto existente si ya hay uno creado
open_project ./myproject/myproject.xpr

# Crear bloque PS con preset de la placa
create_bd_design -name mydesign
add_files -norecurse xck26-sfvc784-2LV-c.xsa
apply_bd_automation -interface clk -name auto_pl_clk0 -type embedded_clkin -clk xilinx.com:board_xilinx_com:part0:1.4::pl_clk0 -phase 0.000 [get_bd_pins pl_clk0/Clk]
apply_bd_automation -interface reset -name auto_pl_reset -type simple_reset -reset xilinx.com:board_xilinx_com:part0:1.4::peripheral_aresetn -phases RST_ACTIVE

# Crear bloque AXI SmartConnect
create_bd_cell -type ip -vlnv libro-fpga:libro:axi_smartconnect:1.0 axi_smartconnect_0 -path /home/user/repo/libro-fpga/libro/fft_axi/1.0
apply_bd_automation -interface aclk -name auto_axi_smartconnect_0_aclk -type embedded_clkin -clk xilinx.com:board_xilinx_com:part0:1.4::pl_clk0 -phase 0.000 [get_bd_pins axi_smartconnect_0/aclk]
apply_bd_automation -interface arst -name auto_axi_smartconnect_0_arst -type simple_reset -reset xilinx.com:board_xilinx_com:part0:1.4::peripheral_aresetn -phases RST_ACTIVE
assign_bd_address axi_smartconnect_0/S_AXI

# Crear bloque Processor System Reset
create_bd_cell -type ip -vlnv xilinx.com:ip:ps_reset_generator_r2_ps:5.3 ps_reset_generator_r2_ps_0
apply_bd_automation -interface aclk -name auto_ps_reset_generator_r2_ps_0_aclk -type embedded_clkin -clk xilinx.com:board_xilinx_com:part0:1.4::pl_clk0 -phase 0.000 [get_bd_pins ps_reset_generator_r2_ps_0/slowest_sync_clk]
apply_bd_automation -interface arst -name auto_ps_reset_generator_r2_ps_0_arst -type simple_reset -reset xilinx.com:board_xilinx_com:part0:1.4::peripheral_aresetn -phases RST_ACTIVE

# Crear bloque AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma_r5_axidma:7.1 axi_dma_0
apply_bd_automation -interface aclk -name auto_axi_dma_0_aclk -type embedded_clkin -clk xilinx.com:board_xilinx_com:part0:1.4::pl_clk0 -phase 0.000 [get_bd_pins axi_dma_0/S_AXI_ACLK]
apply_bd_automation -interface arst -name auto_axi_dma_0_arst -type simple_reset -reset xilinx.com:board_xilinx_com:part0:1.4::peripheral_aresetn -phases RST_ACTIVE
assign_bd_address axi_dma_0/S_AXI

# Crear bloque xlconcat
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat_r5:2.1 xlconcat_0
apply_bd_automation -interface aclk -name auto_xlconcat_0_aclk -type embedded_clkin -clk xilinx.com:board_xilinx_com:part0:1.4::pl_clk0 -phase 0.000 [get_bd_pins xlconcat_0/Clk]
apply_bd_automation -interface arst -name auto_xlconcat_0_arst -type simple_reset -reset xilinx.com:board_xilinx_com:part0:1.4::peripheral_aresetn -phases RST_ACTIVE

# Conectar bloques
connect_bd_net [get_bd_pins ps_reset_generator_r2_ps_0/peripheral_aresetn] [get_bd_pins xlconcat_0/arst]
connect_bd_net [get_bd_pins axi_dma_0/m_axi_aclk] [get_bd_pins pl_clk0/Clk]
connect_bd_net [get_bd_pins axi_dma_0/m_axi_aresetn] [get_bd_pins ps_reset_generator_r2_ps_0/peripheral_aresetn]

# Asignar direcciones de memoria
assign_bd_address -interface m_axi -offset 0x00000000 -region M_AXI_HPM0_FPD fft_axi_0/S_AXI

# Validar diseño
validate_bd_design
