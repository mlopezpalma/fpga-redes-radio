set_param general.maxThreads 4

create_project -name libro_fpga_prj -part xck26-sfvc784-2LV-c -force

set repo_path [lindex $argv 0]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:captura_dvp_axi:1.0/hdl/*"]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:mediana_axi:1.0/hdl/*"]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:sobel_axi:1.0/hdl/*"]
add_files -norecurse -fileset sources_1 [glob -nocomplain -directory $repo_path "libro-fpga:libro:centroide_axi:1.0/hdl/*"]

open_bd_design [get_property bd_name [current_project]]

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net s_axis_data_fifo_m00_axi [get_bd_pins libro_captura_dvp_axi/s_axis]
connect_bd_intf_net -net mediana_axi_s_axis [get_bd_pins libro_mediana_axi/s_axis_x]
connect_bd_intf_net -net sobel_axi_s_axis [get_bd_pins libro_sobel_axi/s_axis_x]
connect_bd_intf_net -net centroide_axi_s_axis [get_bd_pins libro_centroide_axi/s_axis_x]

# Conecta IPs a axis_data_fifo
connect_bd_intf_net -net m00_axis_data_fifo_m_axis [get_bd_pins libro_captura_dvp_axi/m_axis_y]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins libro_mediana_axi/s_axis_x]
connect_bd_intf_net -net sobel_axi_m_axis [get_bd_pins libro_sobel_axi/s_axis_x]

# Conecta IPs a centroide
connect_bd_intf_net -net m00_axis_data_fifo_m_axis [get_bd_pins libro_centroide_axi/m_axis_res]
connect_bd_intf_net -net libro_captura_dvp_axi/tuser [get_bd_pins libro_mediana_axi/tuser]
connect_bd_intf_net -net libro_mediana_axi/tuser [get_bd_pins libro_sobel_axi/tuser]
connect_bd_intf_net -net libro_sobel_axi/tuser [get_bd_pins libro_centroide_axi/tuser]

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/m_axis_y [get_bd_pins libro_mediana_axi/s_axis_x]
connect_bd_intf_net -net libro_mediana_axi/m_axis_y [get_bd_pins libro_sobel_axi/s_axis_x]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_0

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_0

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_0/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_0/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_1

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_1

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_1/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_1/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_2

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_2

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_2/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_2/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_3

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_3

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_3/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_3/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_4

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_4

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_4/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_4/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_5

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_5

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_5/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_5/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_6

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_6

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_6/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_6/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_7

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_7

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_7/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_7/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_8

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_8

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_8/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_8/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_9

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_9

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_9/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_9/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_10

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_10

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_10/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_10/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_11

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_11

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_11/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_11/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_12

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_12

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_12/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_12/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_13

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_13

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_13/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_13/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_14

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_14

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_14/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_14/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_15

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_15

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_15/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_15/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_16

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_16

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_16/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_16/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_17

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_17

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_17/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_17/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_18

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_18

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_18/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_18/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_19

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_19

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_19/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_19/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_20

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_20

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_20/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_20/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_21

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_21

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_21/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_21/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_22

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_22

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_22/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_22/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_23

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_23

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_23/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_23/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_24

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_24

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_24/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_24/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_25

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_25

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_25/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_25/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_26

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_26

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_26/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_26/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_27

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_27

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_27/s_axis_aclk]
connect_bd_intf_net -net mediana_axi_m_axis [get_bd_pins axis_data_fifo_27/m_axis_aclk]

# Conecta IPs a centroide
connect_bd_intf_net -net libro_centroide_axi/irq [get_bd_pins pl_ps_irq0]

# Crea Processor System Reset y AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:5.7.0 zynq_ultra_ps_e_28

# Crea axis_data_fifo
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo_v2_1_12:1.0 axis_data_fifo_28

# Conecta IPs a AXI SmartConnect
connect_bd_intf_net -net libro_captura_dvp_axi/s_axis [get_bd_pins axis_data_fifo_28/s_axis_aclk]
connect_bd
