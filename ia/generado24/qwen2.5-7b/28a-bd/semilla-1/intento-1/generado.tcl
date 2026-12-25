set_param general.maxThreads 4

create_project proj KV260 -part xck26-sfvc784-2LV-c
update_compile_order -clean -force
read_ip [lindex $argv 0]

set_property board_part xilinx.com:kv260_som:part0:1.4 [current_design]
create_bd_design "KV260"

# Create PS Zynq UltraScale+ MPSoC with preset from the board
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq

set_propertypreset zynq_ultra_ps_e_zynq_preset KV260 [get_bd_cells zynq]

# Create AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_sc

# Processor System Reset by apply_bd_automation
apply_bd_automation -rule xil_default_uni_processor_system -config {makeprocessor 0 masterкл 1 slave 0} [get_bd_cells zynq]

# Create AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma

set_property -dict [list CONFIG.S_SC_ACLK {pl_clk0} CONFIG.S_AXIS_DATA_TDATA_WIDTH {32}] [get_bd_cells axi_dma]

# Create FFT IP
create_ip -name fft_axi -version 1.0 -vendor libro-fpga.com -library libro -module_name fft_axi

set_property -dict [list CONFIG.FFT_SIZE {1024} CONFIG.BINARITY {COMPLEX}] [get_ips fft_axi]

# Connect AXI DMA to FFT IP
connect_bd_intf_net [get_bd_intf_pins axi_dma/S_AXIS_DEVICE] [get_bd_intf_pins fft_axi/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axi_dma/M_AXIS_DEVICE] [get_bd_intf_pins fft_axi/M_AXIS]

# Create SmartConnect for S_AXI_HP0_FPD
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc_hp

# Connect AXI DMA to S_AXI_HP0_FPD
connect_bd_intf_net [get_bd_intf_pins axi_dma/S_AXI_CONTROL] [get_bd_intf_pins sc_hp/M_S_AXI_0]

# Connect registers and FFT IP to M_AXI_HPM0_FPD
connect_bd_intf_net -boundary_type upper [get_bd_intf_pins zynq/M_AXI_HPM0_FPD] [get_bd_intf_pins fft_axi/S_AXI_CONTROL]
connect_bd_addr [get_bd_addr_segs {zynq/M_AXI_HPM0_FPD/Reg}] [get_bd_addr_segs {fft_axi/S_AXI_CONTROL/Reg}]

# Connect interrupts from AXI DMA to pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xl_concat
connect_bd_intf_net [get_bd_intf_pins axi_dma/s_axis_tstrobe] [get_bd_intf_pins xl_concat/din]
connect_bd_port [get_bd_ports pl_ps_irq0] [get_bd_intf_pins xl_concat/dout]

# Connect clock and reset
set_property -dict [list CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {peripheral_aresetn}] [get_bd_cells axi_dma]
set_property -dict [list CONFIG.ACLK {pl_clk0} CONFIG.ARESETN {peripheral_aresetn}] [get_bd_cells fft_axi]

# Assign addresses and validate design
assign_bd_address
validate_bd_design

puts "Design validated successfully"
