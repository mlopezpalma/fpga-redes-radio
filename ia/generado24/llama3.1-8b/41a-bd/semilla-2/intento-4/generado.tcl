set_param general.maxThreads 4

create_project -name libro_fpga_design -dir ./libro_fpga_design -part xck26-sfvc784-2LV-c

if {[info exists repo]} {
    set_property source_repo $repo [current_project]
} else {
    puts "Error: El repositorio no se ha especificado"
}

create_bd_design -name design_1

apply_bd_automation -interface clock -name auto_clock__clk_wiz -filter "CLKLK" -param_freqHz 100000000
apply_bd_automation -interface reset -name auto_reset__proc_sys_reset -filter "RESET" -param proc_sys_reset_reset_type ProcSysResetResetType_SWR

set_property -dict [list CONFIG.PS_HAS_HPM == "1" \
                   CONFIG.PS_S_AXI_DATA_WIDTH == 32 \
                   CONFIG.PS7_CLK0_FREQ_HZ == 100000000] [get_bd_cells zynq_ultra_ps_e]

set_property -dict [list CONFIG.S_AXIS_PAR_DATA_WIDTH == 32 \
                   CONFIG.M_AXIS_DISP_DATA_WIDTH == 32] [get_bd_cells estereo_sad_axi]

create_bd_cell -type ip -vlnv libro-fpga:libro:estereo_sad_axi:1.0 estereo_sad_axi

create_bd_port -dir O -from 0 -to 511 m_axis_disp
create_bd_port -dir I -from 0 -to 511 s_axis_par

create_bd_cell -type ip -vlnv xilinx.com:ip:axi4_stream_data_fifo:2.1 axis_data_fifo_0
set_property -dict [list CONFIG.S_AXIS_PAR_DATA_WIDTH == 32 \
                   CONFIG.M_AXIS_DISP_DATA_WIDTH == 32] [get_bd_cells axis_data_fifo_0]

create_bd_cell -type ip -vlnv xilinx.com:ip:axi4_stream_data_fifo:2.1 axis_data_fifo_1
set_property -dict [list CONFIG.S_AXIS_PAR_DATA_WIDTH == 32 \
                   CONFIG.M_AXIS_DISP_DATA_WIDTH == 32] [get_bd_cells axis_data_fifo_1]

connect_bd_port -net m_axis_disp [get_bd_ports m_axis_disp]
connect_bd_net -net s_axis_par [get_bd_ports s_axis_par]

set_property -dict [list CONFIG.S_AXIS_PAR_DATA_WIDTH == 32 \
                   CONFIG.M_AXIS_DISP_DATA_WIDTH == 32] [get_bd_cells axis_data_fifo_0]
set_property -dict [list CONFIG.S_AXIS_PAR_DATA_WIDTH == 32 \
                   CONFIG.M_AXIS_DISP_DATA_WIDTH == 32] [get_bd_cells axis_data_fifo_1]

connect_bd_net -net axis_data_fifo_0_s_axis_par_clk [get_bd_ports pl_clk0]
connect_bd_net -net axis_data_fifo_1_m_axis_disp_clk [get_bd_ports pl_clk0]
connect_bd_net -net axis_data_fifo_0_s_axis_par_reset_n [get_bd_ports proc_sys_reset_reset_n]
connect_bd_net -net axis_data_fifo_1_m_axis_disp_reset_n [get_bd_ports proc_sys_reset_reset_n]

set_property -dict [list CONFIG.FREQ_HZ == 100000000] [get_bd_ports pl_clk0]

assign_bd_address -tree /libro_fpga_design/libro_fpga_design/design_1/zynq_ultra_ps_e/proc_sys_reset/s_axi_aclk

validate_bd_design
