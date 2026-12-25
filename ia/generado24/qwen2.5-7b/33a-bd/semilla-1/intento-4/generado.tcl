set_param general.maxThreads 4

# Create a new project if it doesn't exist
if {[catch {open_project kv260_top.xpr}]} {
    create_project -force kv260_top kv260_top -part xck26-sfvc784-2LV-c
}

create_bd_design "top"

# Create Zynq UltraPS E
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property preset {KV260_SOM} [get_bd_cells zynq_ultra_ps_e_0]
set_property CONFIG.ACLK_FREQUENCY 100000000 [get_bd_cells zynq_ultra_ps_e_0]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_0

# Create Sobel IP
set sobel_ip_path $argv0
create_bd_cell -type ip -vlnv libro-fpga:libro:sobel_axi:1.0 sobel_axi_0
file copy -force [file join $sobel_ip_path sobel_axi_1_0.xci] [get_property "QSYS_SIMDIR" [current_fileset]]
set_property CONFIG.AXI_ADDR_WIDTH 32 [get_bd_cells sobel_axi_0]

# Connect IP to SmartConnect
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] -boundary_type upper -interface_name M_AXI_HPM0_FPD [get_bd_intf_pins axi_interconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins sobel_axi_0/M_AXI] -boundary_type upper -interface_name M_AXI [get_bd_intf_pins axi_interconnect_0/S01_AXI]

# Create AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_0
set_property SCATTER_GATHER false [get_bd_cells axi_dma_0]
set_property CONFIG.S_AXIS_TDATA_WIDTH 8 [get_bd_cells axi_dma_0]

# Connect DMA to IP and SmartConnect
connect_bd_intf_net [get_bd_intf_pins sobel_axi_0/S_AXIS_X] -boundary_type upper -interface_name S_AXIS_X [get_bd_intf_pins axi_dma_0/M_AXI_SG]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXIS_MM2S] -boundary_type upper -interface_name M_AXIS_MM2S [get_bd_intf_pins sobel_axi_0/S_AXIS_Y]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_S2MM] -boundary_type upper -interface_name S_AXIS_S2MM [get_bd_intf_pins sobel_axi_0/M_AXIS_X]

# Connect DMA to SmartConnect
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_CONTROL_READ] -boundary_type upper -interface_name S_AXI_CONTROL_READ [get_bd_intf_pins axi_interconnect_0/M02_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/S_AXI_CONTROL_WRITE] -boundary_type upper -interface_name S_AXI_CONTROL_WRITE [get_bd_intf_pins axi_interconnect_0/M03_AXI]

# Connect DMA to PS
connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0_FPD] -boundary_type upper -interface_name S_AXI_HP0_FPD [get_bd_intf_pins axi_interconnect_0/M04_AXI]

# Connect AXI DMA interrupts to PS
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins xlconcat_0/In0]
connect_bd_net [get_bd_pins axi_dma_0/interrupt] [get_bd_pins xlconcat_0/In1]
connect_bd_intf_net [get_bd_intf_pins xlconcat_0/Dout] -boundary_type upper -interface_name S_AXI_HP0_FPD [get_bd_intf_pins zynq_ultra_ps_e_0/S_AXI_HP0]

# Connect clock and reset
set_property C_CLK_FREQ 100000000 [get_bd_cells axi_dma_0]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] -boundary_type upper [get_bd_pins axi_dma_0/ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/peripheral_aresetn] -boundary_type upper [get_bd_pins axi_dma_0/aresetn]

# Assign addresses and validate design
assign_bd_address
validate_bd_design

puts "Design validated successfully"
