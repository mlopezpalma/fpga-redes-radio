set_param general.maxThreads 4
create_project kv260_project kv260_project -part xck26-sfvc784-2LV-c

# Asegurarse de que la ruta del archivo sea correcta
read_ip [lindex $argv 0]/libro-fpga/libro/mod_qpsk_axi/1.0.mod_qpsk_axi.xci
read_ip [lindex $argv 0]/libro-fpga/libro/demod_qpsk_axi/1.0.demod_qpsk_axi.xci

create_bd_design kv260设计

set bd [get_bd_designs kv260设计]

add_bd_intf_port $bd M_AXI_HPM0_FPD
add_bd_addr_map $bd S00_AXI_0 [list 0x40000000 32]
make_bd_intf_pins_external $bd M_AXI_HPM0_FPD

set aclk [create_bd_pin {aclk}]
set aresetn [create_bd_pin {aresetn}]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 S00AXICtrl
set_property -dict [list CONFIG.NUM_MI {2} CONFIG.S_00_AXI_TDATA_WIDTH {32}] [get_bd_cells S00AXICtrl]
create_bd_pin {S00_AXI_ACLK}
create_bd_pin {S00_AXI_ARESETN}

connect_bd_net [get_bd_pins aclk] [get_bd_pins S00AXICtrl/S00_AXI_ACLK]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins S00AXICtrl/S00_AXI_ARESETN]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 PSReset
set_property -dict [list CONFIG.C_AUX_RESET_HIGH {1} CONFIG.C_SLR_GROUP {}] [get_bd_cells PSReset]
create_bd_pin {pl_resetn}
connect_bd_net [get_bd_pins aresetn] [get_bd_pins PSReset/slowest_sync_out]

create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 ZU
set_property -dict [list CONFIG.PSU_VERSION "1.4" CONFIG.PSU_TYPE "xilinx.com:kv260_som:part0:1.4"] [get_bd_cells ZU]
apply_bd_automation -rule xilinx.com:bd_templating:processor:1.0 -config {ip_name processor_0} $bd
set_property -dict [list CONFIG.PSU_M_AXI_HPM0_FPD_ADDR_WIDTH {32} CONFIG.PSU_M_AXI_HPM0_FPD_DATA_WIDTH {32}] [get_bd_cells ZU]
create_bd_pin {pl_clk0}
connect_bd_net [get_bd_pins pl_clk0] [get_bd_pins ZU/pl_clk0]

set mod_qpsk_axi [create_bd_cell -type ip -vlnv xilinx.com:ip:libro-fpga:libro:mod_qpsk_axi:1.0 ModQPSK]
set_property -dict [list CONFIG.ACLK {S00AXICtrl/S00_AXI_ACLK} CONFIG.ARESETN {PSReset/mb_resetn}] [get_bd_cells ModQPSK]
create_bd_pin {s_axis_d}
connect_bd_net [get_bd_pins aclk] [get_bd_pins mod_qpsk_axi/aclk]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins mod_qpsk_axi/aresetn]
set_property -dict [list CONFIG.TDATA_NUM_BYTES {1}] [get_bd_intf_pins mod_qpsk_axi/s_axis_d]

set demod_qpsk_axi [create_bd_cell -type ip -vlnv xilinx.com:ip:libro-fpga:libro:demod_qpsk_axi:1.0 DemodQPSK]
set_property -dict [list CONFIG.ACLK {S00AXICtrl/S00_AXI_ACLK} CONFIG.ARESETN {PSReset/mb_resetn}] [get_bd_cells demod_qpsk_axi]
create_bd_pin {s_axis_iq}
connect_bd_net [get_bd_pins aclk] [get_bd_pins demod_qpsk_axi/aclk]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins demod_qpsk_axi/aresetn]
set_property -dict [list CONFIG.TDATA_NUM_BYTES {4}] [get_bd_intf_pins demod_qpsk_axi/s_axis_iq]

connect_bd_intf_net [get_bd_intf_pins ModQPSK/m_axis_iq] [get_bd_intf_pins S00AXICtrl/S00_AXI_M01_AXIS]
connect_bd_intf_net [get_bd_intf_pins S00AXICtrl/S00_AXI_M00_AXIS] [get_bd_intf_pins DemodQPSK/s_axis_iq]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 SC
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.S_00_AXI_TDATA_WIDTH {32}] [get_bd_cells SC]
connect_bd_net [get_bd_pins aclk] [get_bd_pins SC/S00_AXI_ACLK]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins SC/S00_AXI_ARESETN]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi_smartconnect:2.1 SC
set_property -dict [list CONFIG.NUM_MI {1} CONFIG.S_00_AXI_TDATA_WIDTH {32}] [get_bd_cells SC]
connect_bd_net [get_bd_pins aclk] [get_bd_pins SC/S00_AXI_ACLK]
connect_bd_net [get_bd_pins aresetn] [get_bd_pins SC/S00_AXI_ARESETN]

connect_bd_intf_net [get_bd_intf_pins DemodQPSK/m_axis_z] [get_bd_intf_pins SC/S00_AXI_M00_AXIS]

assign_bd_address -offset 0x41000000 -range 32 -offset_type address [get_bd_addr_segs {S00AXICtrl/S00_AXI/M_AXI_HPM0_FPD }]
validate_bd_design

make_bd_pins_external $bd aclk aresetn S00_AXICtrl_S00_AXI_M01_AXIS_TDATA S00_AXICtrl_S00_AXI_M00_AXIS_TDATA SC_S00_AXI_M00_AXIS_TUSER ModQPSK_s_axis_d DemodQPSK_m_axis_z

set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_pins pl_clk0]
set_property -dict [list CONFIG.FREQ_HZ {100000000}] [get_bd_pins aclk]

save_bd_design
