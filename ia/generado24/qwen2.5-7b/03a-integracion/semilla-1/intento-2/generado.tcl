set_param general.maxThreads 4

set ip_repo [lindex $argv 0]
set output_dir [lindex $argv 1]

create_project -force kv260 ${output_dir} -part xck26-sfvc784-2LV-c
set_property board_part xilinx.com:kv260_som:part0:1.4 [current_project]
update_ip_catalog

source ${ip_repo}/libro/fpga/libro/horner_axi/1.0/system_bd.tcl

create_bd_design kv260

# Add Zynq UltraPS E
add_ip -name zynq_ultra_ps_e -vendor xilinx.com -library ip -version 3.5
set_property -dict [list \
    CONFIG.PSU_VERSION "1.4" \
    CONFIG.NUM_MI "1" \
    CONFIG.M00_INTERFACE "AXI4" \
    CONFIG.M00_DATA_WIDTH.VALUE_SRC "USER" \
    CONFIG.M00_DATA_WIDTH "32" \
    CONFIG.S_AXI_CONTROL_PLANE_ENABLE "false" \
    CONFIG.ACLK_FREQ_HZ "100000000" \
    CONFIG.PSU_PLANCELIST "M_AXI_HPM0_FPD,PL_FIXED_DCM_CLK0_CLK,PL_FIXED_DCM_CLK1_CLK,PL_FIXED_DCM_CLK2_CLK,PL_FIXED_DCM_CLK3_CLK,PL_GPIO_IOM0_0,PL_GPIO_IOM0_1,PL_GPIO_IOM0_2,PL_GPIO_IOM0_3,PL_GPIO_IOM0_4,PL_GPIO_IOM0_5,PL_GPIO_IOM0_6,PL_GPIO_IOM0_7,PL_GPIO_IOM1_0,PL_GPIO_IOM1_1,PL_GPIO_IOM1_2,PL_GPIO_IOM1_3,PL_GPIO_IOM1_4,PL_GPIO_IOM1_5,PL_GPIO_IOM1_6,PL_GPIO_IOM1_7,PL_GPIO_IOM2_0,PL_GPIO_IOM2_1,PL_GPIO_IOM2_2,PL_GPIO_IOM2_3,PL_GPIO_IOM2_4,PL_GPIO_IOM2_5,PL_GPIO_IOM2_6,PL_GPIO_IOM2_7,PL_GPIO_IOM3_0,PL_GPIO_IOM3_1,PL_GPIO_IOM3_2,PL_GPIO_IOM3_3,PL_GPIO_IOM3_4,PL_GPIO_IOM3_5,PL_GPIO_IOM3_6,PL_GPIO_IOM3_7" \
    CONFIG.PSU_PLACELIST "M_AXI_HPM0_FPD,PL_FIXED_DCM_CLK0_CLK,PL_FIXED_DCM_CLK1_CLK,PL_FIXED_DCM_CLK2_CLK,PL_FIXED_DCM_CLK3_CLK,PL_GPIO_IOM0_0,PL_GPIO_IOM0_1,PL_GPIO_IOM0_2,PL_GPIO_IOM0_3,PL_GPIO_IOM0_4,PL_GPIO_IOM0_5,PL_GPIO_IOM0_6,PL_GPIO_IOM0_7,PL_GPIO_IOM1_0,PL_GPIO_IOM1_1,PL_GPIO_IOM1_2,PL_GPIO_IOM1_3,PL_GPIO_IOM1_4,PL_GPIO_IOM1_5,PL_GPIO_IOM1_6,PL_GPIO_IOM1_7,PL_GPIO_IOM2_0,PL_GPIO_IOM2_1,PL_GPIO_IOM2_2,PL_GPIO_IOM2_3,PL_GPIO_IOM2_4,PL_GPIO_IOM2_5,PL_GPIO_IOM2_6,PL_GPIO_IOM2_7,PL_GPIO_IOM3_0,PL_GPIO_IOM3_1,PL_GPIO_IOM3_2,PL_GPIO_IOM3_3,PL_GPIO_IOM3_4,PL_GPIO_IOM3_5,PL_GPIO_IOM3_6,PL_GPIO_IOM3_7" \
    CONFIG.PSU_PDIPLIST "M_AXI_HPM0_FPD,PL_FIXED_DCM_CLK0_CLK,PL_FIXED_DCM_CLK1_CLK,PL_FIXED_DCM_CLK2_CLK,PL_FIXED_DCM_CLK3_CLK,PL_GPIO_IOM0_0,PL_GPIO_IOM0_1,PL_GPIO_IOM0_2,PL_GPIO_IOM0_3,PL_GPIO_IOM0_4,PL_GPIO_IOM0_5,PL_GPIO_IOM0_6,PL_GPIO_IOM0_7,PL_GPIO_IOM1_0,PL_GPIO_IOM1_1,PL_GPIO_IOM1_2,PL_GPIO_IOM1_3,PL_GPIO_IOM1_4,PL_GPIO_IOM1_5,PL_GPIO_IOM1_6,PL_GPIO_IOM1_7,PL_GPIO_IOM2_0,PL_GPIO_IOM2_1,PL_GPIO_IOM2_2,PL_GPIO_IOM2_3,PL_GPIO_IOM2_4,PL_GPIO_IOM2_5,PL_GPIO_IOM2_6,PL_GPIO_IOM2_7,PL_GPIO_IOM3_0,PL_GPIO_IOM3_1,PL_GPIO_IOM3_2,PL_GPIO_IOM3_3,PL_GPIO_IOM3_4,PL_GPIO_IOM3_5,PL_GPIO_IOM3_6,PL_GPIO_IOM3_7" \
    CONFIG.PSU_PWDN "false" \
    CONFIG.PSU_USERCLK0 "true" \
    CONFIG.PSU_USERCLK1 "false" \
    CONFIG.PL_PS_MIN_VDD "1.25" \
    CONFIG.PL_PS_MAX_VDD "1.35" \
] [get_ips zynq_ultra_ps_e]

create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 sys_reset_0
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:2.1 SC_0

# Add Horner AXI IP
horner_0 [get_ips horner_axi] -s_axi {M_AXI_HPM0_FPD}

# Add AXI DMA IP
add_ip -name axi_dma -vendor xilinx.com -library ip -version 7.2
set_property -dict [list \
    CONFIG.S_AXIS_MM2S_TDATA_WIDTH "16" \
    CONFIG.M_AXIS_S2MM_TDATA_WIDTH "16" \
] [get_ips axi_dma]
set_property -name C_SC_ACLK "pl_clk0" [get_ips axi_dma]
set_property -name C_SC_ADDR_WIDTH "8" [get_ips axi_dma]
set_property -name C_SC_DATA_WIDTH "32" [get_ips axi_dma]

create_bd_port -dir I -type rst peripheral_aresetn
create_bd_port -dir O -type clk pl_clk0

# Connect Horner AXI to SmartConnect
connect_bd_net [get_bd_pins SC_0/S_AXI_HP0_FPD] [get_bd_pins horner_0/s_axi]

# Connect AXI DMA to SmartConnect
connect_bd_net [get_bd_pins axi_dma/S_AXI_LITE] [get_bd_pins SC_0/S_AXI_HP0_FPD]
connect_bd_intf_net -intf_net M_AXIS_MM2S [get_bd_intf_pins axi_dma/M_AXIS_MM2S] [get_bd_intf_pins horner_0/s_axis_x]
connect_bd_intf_net -intf_net S_AXIS_S2MM [get_bd_intf_pins axi_dma/S_AXIS_S2MM] [get_bd_intf_pins horner_0/m_axis_y]

# Connect AXI DMA to PS
connect_bd_net [get_bd_pins SC_0/M_AXI_HP0_FPD] [get_bd_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD]
connect_bd_net [get_bd_pins axi_dma/pl_clk0] [get_bd_ports pl_clk0]

# Connect interrupts to PS
create_bd_pin -dir O -from 1 -to 0 interrupt_0
create_bd_pin -dir O -from 1 -to 0 interrupt_1

assign_bd_address [get_bd_addr_segs /horner_0/s_axi/Data/Reg]
validate_bd_design
save_bd_design
