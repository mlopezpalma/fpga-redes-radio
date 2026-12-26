set_param general.maxThreads 4
open_bd_design {project_dir}/kv260.bd
create_bd_cell -type ip -vlnv libro-fpga:libro:nco_axi:1.0 nco_axi_0 -path {ip_repo/libro/nco_axi/1.0}
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.2 zynq_ultra_ps_e_0 -path {ip_repo/xilinx/zynq-ultra-ps-e/1.2}
set_property -dict [list CONFIG.PS_S_AXI_DATA_WIDTH {128} CONFIG.PS_S_AXI_AFW {64}] $zynq_ultra_ps_e_0
create_bd_intf_ip -interface m_axi M_AXI_HPM0_FPD
set_property -dict [list CONFIG.M_AXI_ID_WIDTH {16} CONFIG.M_AXI_ADDR_WIDTH {40}] $M_AXI_HPM0_FPD
set_property -dict [list CONFIG.PL_CLK0_FREQ {100000000}] $zynq_ultra_ps_e_0
create_bd_cell -type ip -vlnv xilinx.com:axi:smartconnect:1.2 smartconnect_0 -path {ip_repo/xilinx/axis_smartconnect/1.2}
set_property -dict [list CONFIG.S_AXI_DATA_WIDTH {128} CONFIG.PL_CLK0_FREQ {100000000}] $smartconnect_0
create_bd_cell -type ip -vlnv xilinx.com:proc_sys_reset:5.0 ps7_reset_0 -path {ip_repo/xilinx/proc-sys-reset/5.0}
set_property -dict [list CONFIG.C_RESET_DEBOUNCE {360} CONFIG.C_RESET_ASSERTION_TIME {150}] $ps7_reset_0
create_bd_cell -type ip -vlnv xilinx.com:xlslice:1.0 xlslice_0 -path {ip_repo/xilinx/xlslice/1.0}
set_property -dict [list CONFIG.IN_DATA_WIDTH {16} CONFIG.IN_DATA {seno}] $xlslice_0
set_property -dict [list CONFIG.SLICE_POINT {8}] $xlslice_0
create_bd_intf_ip -interface axi dac
set_property -dict [list CONFIG.DAC_DATA_WIDTH {8} CONFIG.DAC_ADDR_WIDTH {32}] $dac
connect_bd_net [get_bd_ports dac] [get_bd_cells xlslice_0/DOUT]
create_bd_intf_ip -interface axi coseno
set_property -dict [list CONFIG.COSENO_DATA_WIDTH {16} CONFIG.COSENO_ADDR_WIDTH {32}] $coseno
connect_bd_net [get_bd_ports coseno] [get_bd_cells nco_axi_0/DOUT]
assign_bd_address -interface axi -offset 0x40000000 $dac
validate_bd_design -flow {Synthesis} -design kv260
apply_bd_automation -interface aclk -name auto_pl_clk0 -instance [get_bd_cells zynq_ultra_ps_e_0] -type clock 100000000
apply_bd_automation -interface avmm -name auto_m_axi_hpmpd -instance [get_bd_intf_pins M_AXI_HPM0_FPD/M_AXI] -type m_axi
apply_bd_automation -interface axi4 -name auto_s_axis -instance [get_bd_cells nco_axi_0] -type s_axis
apply_bd_automation -interface avmm -name auto_m_axi_hpmpd -instance [get_bd_intf_pins M_AXI_HPM0_FPD/M_AXI] -type m_axi
if {[get_bd_intf_pins M_AXI_HPM0_FPD/M_AXI] eq $nco_axi_0/DOUT} {
    puts "La IP se ha agregado correctamente al mapa de M_AXI_HPM0_FPD"
} else {
    error "No se pudo agregar la IP al mapa de M_AXI_HPM0_FPD"
}
