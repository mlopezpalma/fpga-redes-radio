set_param general.maxThreads 4

create_project -name libro_fpga_prj -part xck26-sfvc784-2LV-c -force

set repo_path [lindex $argv 0]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:captura_dvp_axi:1.0/hdl/*"]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:mediana_axi:1.0/hdl/*"]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:sobel_axi:1.0/hdl/*"]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:centroide_axi:1.0/hdl/*"]

open_bd_design [get_property bd_name [current_project]]

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net s_axis_data_fifo_m00_axi [get_bd_pins libro_captura_dvp_axi/s_axis]
connect_bd_intf_net -net mediana_axi_s_axis [get_bd_pins libro_mediana_axi/s_axis_x]
connect_bd_intf_net -net sobel_axi_s_axis [get_bd_pins libro_sobel_axi/s_axis_x]
connect_bd_intf_net -net centroide_axi_s_axis [get_bd_pins libro_centroide_axi/s_axis_x]

# Connect IPs to axis_data_fifo
connect_bd_intf_net -net m00_axis_data_fifo_m_axis [get_bd_pins libro_captura_dvp_axi/m_axis_y]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins libro_mediana_axi/s_axis_x]
connect_bd_intf_net -net sobel_axi_m_axis [get_bd_pins libro_sobel_axi/s_axis_x]

# Connect IPs to centroide
connect_bd_intf_net -net m00_axis_data_fifo_m_axis [get_bd_pins libro_centroide_axi/m_axis_res]
connect_bd_intf_net -net libro_captura_dvp_axi/tuser [get_bd_pins libro_mediana_axi/tuser]
connect_bd_intf_net -net libro_mediana_axi/tuser [get_bd_pins libro_sobel_axi/tuser]
connect_bd_intf_net -net libro_sobel_axi/tuser [get_bd_pins libro_centroide_axi/tuser]

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/m_axis_y [get_bd_pins libro_mediana_axi/s_axis_x]
connect_bd_intf_net -net libro_mediana_axi/m_axis_y [get_bd_pins libro_sobel_axi/s_axis_x]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_0
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_0_100M -instance auto_generated_mig7s_clk_wiz_0_100M -filter IP

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_1
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_1_100M -instance auto_generated_mig7s_clk_wiz_1_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_0

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_0/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_0/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_2
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_2_100M -instance auto_generated_mig7s_clk_wiz_2_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_1

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_1/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_1/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_3
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_3_100M -instance auto_generated_mig7s_clk_wiz_3_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_2

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_2/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_2/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_4
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_4_100M -instance auto_generated_mig7s_clk_wiz_4_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_3

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_3/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_3/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_5
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_5_100M -instance auto_generated_mig7s_clk_wiz_5_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_4

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_4/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_4/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_6
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_6_100M -instance auto_generated_mig7s_clk_wiz_6_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_5

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_5/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_5/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_7
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_7_100M -instance auto_generated_mig7s_clk_wiz_7_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_6

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_6/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_6/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_8
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_8_100M -instance auto_generated_mig7s_clk_wiz_8_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_7

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_7/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_7/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_9
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_9_100M -instance auto_generated_mig7s_clk_wiz_9_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_8

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_8/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_8/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_10
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_10_100M -instance auto_generated_mig7s_clk_wiz_10_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_9

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_9/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_9/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_11
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_11_100M -instance auto_generated_mig7s_clk_wiz_11_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_10

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_10/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_10/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_12
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_12_100M -instance auto_generated_mig7s_clk_wiz_12_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_11

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_11/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_11/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_13
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_13_100M -instance auto_generated_mig7s_clk_wiz_13_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_12

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_12/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_12/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_14
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_14_100M -instance auto_generated_mig7s_clk_wiz_14_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_13

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_13/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_13/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_15
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_15_100M -instance auto_generated_mig7s_clk_wiz_15_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_14

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_14/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_14/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_16
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_16_100M -instance auto_generated_mig7s_clk_wiz_16_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_15

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_15/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_15/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_17
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_17_100M -instance auto_generated_mig7s_clk_wiz_17_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_16

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_16/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_16/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_18
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_18_100M -instance auto_generated_mig7s_clk_wiz_18_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_17

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_17/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_17/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_19
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_19_100M -instance auto_generated_mig7s_clk_wiz_19_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_18

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_18/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_18/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_20
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_20_100M -instance auto_generated_mig7s_clk_wiz_20_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_19

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_19/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_19/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_21
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_21_100M -instance auto_generated_mig7s_clk_wiz_21_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_20

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_20/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_20/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_22
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_22_100M -instance auto_generated_mig7s_clk_wiz_22_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_21

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_21/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_21/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_23
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_23_100M -instance auto_generated_mig7s_clk_wiz_23_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_22

# Connect IPs to AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_22/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_22/m_axis_aclk]

# Connect IPs to centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Create Processor System Reset and AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_24
apply_bd_automation -interface clock -name auto_generated_mig7s_clk_wiz_24_100M -instance auto_generated_mig7s_clk_wiz_24_100M -filter IP

# Create axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_23

# Connect
