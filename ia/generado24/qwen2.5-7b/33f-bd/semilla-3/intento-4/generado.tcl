# Inicializar el proyecto
create_project -force morphology_kria_kv260 kv260_som -part xck26-sfvc784-2LV-c

# Establecer parámetros generales
set_param general.maxThreads 4

# Crear el diseño de bloques
create_bd_design "morphology_kria_kv260"

# Set up the PS Zynq and AXI interconnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 sys_ps7
apply_bd_automation -rule xil_default_adaptor -config {address_offset 0x40000000} [get_bd_addr_segs ps7/Data/Reg]
set_property preset "kv260_som" [get_bd_cells sys_ps7]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_intercon

# Create Morphology IPs and connect to PS Zynq M_AXI_HPM0_FPD
create_ip -name morphology_axi -version 1.0 -vendor libro-fpga.libro -library ip -module_name erosion
set erosion_ip [get_ips erosion]
set_property -dict [list CONFIG.aclk {ps7/pl_clk0} CONFIG.arstn {ps7/mb_debug_sys_rst}] $erosion_ip

create_ip -name morphology_axi -version 1.0 -vendor libro-fpga.libro -library ip -module_name dilation
set dilation_ip [get_ips dilation]
set_property -dict [list CONFIG.aclk {ps7/pl_clk0} CONFIG.arstn {ps7/mb_debug_sys_rst}] $dilation_ip

# Connect erosion to PS Zynq M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_intf_nets {erosion/S_AXIS_X_0}] -boundary_type upper -address_width 32 [get_bd_intf_pins axi_intercon/M00_ASI]
connect_bd_intf_net [get_bd_intf_nets {erosion/M_AXIS_Y_0}] -boundary_type lower -address_width 32 [get_bd_intf_pins dilation/S_AXIS_X_0]

# Connect dilation to PS Zynq M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_intf_nets {dilation/S_AXIS_X_0}] -boundary_type upper -address_width 32 [get_bd_intf_pins axi_intercon/M01_ASI]
connect_bd_intf_net [get_bd_intf_nets {dilation/M_AXIS_Y_0}] -boundary_type lower -address_width 32 [get_bd_intf_pins axi_dma/TX]

# Create AXI DMA
create_ip -name axi_dma -version 7.1 -vendor xilinx.com -library ip -module_name axi_dma
set_property -dict [list CONFIG.axi_target {axi_intercon/S00_AXI} CONFIG.axi_data_width {32}] $axi_dma

# Connect DMA to erosion and dilation
connect_bd_intf_net [get_bd_intf_nets {axi_dma/M_AXIS_MM2S_0}] -boundary_type upper -address_width 32 [get_bd_intf_pins erosion/S_AXIS_X_0]
connect_bd_intf_net [get_bd_intf_nets {axi_dma/S_AXIS_S2MM_0}] -boundary_type lower -address_width 32 [get_bd_intf_pins dilation/M_AXIS_Y_0]

# Connect DMA to S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 smart_connect_hp0
connect_bd_intf_net [get_bd_intf_nets {axi_dma/S_AXI_CONTROL}] -boundary_type upper [get_bd_intf_pins smart_connect_hp0/M00_ASI]
connect_bd_intf_net [get_bd_intf_nets {smart_connect_hp0/S00_AXI}] -boundary_type lower [get_bd_intf_pins axi_dma/M_AXIS_MM2S_0]

# Connect DMA to PS Zynq M_AXI_HPM0_FPD
connect_bd_intf_net [get_bd_intf_nets {axi_dma/M_AXI_MM2S}] -boundary_type upper -address_width 32 [get_bd_intf_pins axi_intercon/S01_ASI]
connect_bd_intf_net [get_bd_intf_nets {axi_dma/M_AXI_S2MM}] -boundary_type lower -address_width 32 [get_bd_intf_pins axi_intercon/S02_ASI]

# Connect DMA interrupts to PS Zynq PL
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 concat_irq
add_bd_intf_pin -name interrupt_concat -mode Slave -dir O [get_bd_cells concat_irq]
connect_bd_intf_net [get_bd_intf_nets {axi_dma/INTERRUPT}] -boundary_type upper [get_bd_intf_pins concat_irq/dout]

# Connect PS Zynq PL and peripheral reset to DMA
connect_bd_net [get_bd_pins axi_dma/pl_clk0] [get_bd_pins ps7/pl_clk0]
connect_bd_net [get_bd_pins axi_dma/peripheral_aresetn] [get_bd_pins ps7/mb_debug_sys_rst]

# Connect PS Zynq M_AXI_HPM0_FPD to DMA and morphology IPs
assign_bd_address -offset 0x40100000 -range 0x20000000 [get_bd_addr_segs {axi_intercon/S01_ASI }]
assign_bd_address -offset 0x40300000 -range 0x20000000 [get_bd_addr_segs {axi_dma/M_AXI_S2MM }]
assign_bd_address -offset 0x40500000 -range 0x20000000 [get_bd_addr_segs {erosion/S_AXIS_X_0 }]
assign_bd_address -offset 0x40700000 -range 0x20000000 [get_bd_addr_segs {dilation/S_AXIS_X_0 }]

# Validate the design
validate_bd_design

# Finalizar el proyecto
close_project
