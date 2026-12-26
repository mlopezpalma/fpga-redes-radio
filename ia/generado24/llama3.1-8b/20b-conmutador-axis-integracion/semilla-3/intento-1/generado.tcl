# Configuración inicial
set_param general.maxThreads 4

# Cargar la placa KV260
create_project -name kv260_som -part xck26-sfvc784-2LV-c -force

# Agregar la IP zynq_ultra_ps_e con apply_board_preset
add_ip -module_name zynq_ultra_ps_e -path /home/user/ip/ [get_files /home/user/xilinx.com:kv260_som:part0:1.4/zynq_ultra_ps_e.xmp]
apply_board_preset -board kv260_som

# Configurar la reloj del PS
set_property PROGRAM.CABLE_LOCK 1 [current_design]
set_property CONFIG.FCLK_CLK0_FREQ 100.000000 [get_bd_cells zynq_ultra_ps_e]

# Agregar la IP M_AXI_HPM0_FPD de 32 bits
add_ip -module_name M_AXI_HPM0_FPD -path /home/user/ip/ [get_files /home/user/xcu250-ffva1156-1L-e/xilinx.com:ip:axi_infrastructure_rtl:2.1/M_AXI_HPM0_FPD.xmp]
set_property CONFIG.Pipelined 1 [get_bd_cells M_AXI_HPM0_FPD]

# Agregar la IP libro-fpga:libro:conmutador_axi:1.0
add_xilinx_ip -module_name conmutador_axi -path /home/user/ip_dir/ [get_files /home/user/libro-fpga:libro:conmutador_axi:1.0/conmutador_axi.xmp]
set_property CONFIG.AXI_SLAVE 1 [get_bd_cells conmutador_axi]
set_property CONFIG.AXI_MASTER 1 [get_bd_cells conmutador_axi]

# Agregar dos AXI DMA de 16 bits
add_ip -module_name axi_dma_0 -path /home/user/ip/ [get_files /home/user/xilinx.com:ip:axi_dma_rtl:7.2/axi_dma.xmp]
set_property CONFIG.M_AXI_DATA_WIDTH 16 [get_bd_cells axi_dma_0]
set_property CONFIG.S_AXIS_DATA_WIDTH 16 [get_bd_cells axi_dma_0]

add_ip -module_name axi_dma_1 -path /home/user/ip/ [get_files /home/user/xilinx.com:ip:axi_dma_rtl:7.2/axi_dma.xmp]
set_property CONFIG.M_AXI_DATA_WIDTH 16 [get_bd_cells axi_dma_1]
set_property CONFIG.S_AXIS_DATA_WIDTH 16 [get_bd_cells axi_dma_1]

# Conectar los DMA a los puertos AXI
connect_bd_net -net s_axis_x0 [get_bd_pins conmutador_axi/s_axis_tvalid] [get_bd_pins axi_dma_0/s_axis_x0]
connect_bd_net -net m_axis_y0 [get_bd_pins axi_dma_0/m_axis_y0] [get_bd_pins conmutador_axi/m_axis_tready]

connect_bd_net -net s_axis_x1 [get_bd_pins conmutador_axi/s_axis_tvalid] [get_bd_pins axi_dma_1/s_axis_x1]
connect_bd_net -net m_axis_y1 [get_bd_pins axi_dma_1/m_axis_y1] [get_bd_pins conmutador_axi/m_axis_tready]

# Conectar los puertos externos a s_axis_x2 y s_axis_x3
connect_bd_net -net s_axis_x2 [get_bd_ports s_axis_x2] [get_bd_pins axi_dma_0/s_axis_x2]
connect_bd_net -net s_axis_x3 [get_bd_ports s_axis_x3] [get_bd_pins axi_dma_1/s_axis_x3]

# Conectar los maestros de los DMA a S_AXI_HP0_FPD
add_ip -module_name M_AXI_HPM0_FPD -path /home/user/ip/ [get_files /home/user/xcu250-ffva1156-1L-e/xilinx.com:ip:axi_infrastructure_rtl:2.1/M_AXI_HPM0_FPD.xmp]
set_property CONFIG.Pipelined 1 [get_bd_cells M_AXI_HPM0_FPD]

connect_bd_net -net S_AXI_HP0_FPD_ACLK [get_bd_pins conmutador_axi/aclk] [get_bd_pins M_AXI_HPM0_FPD/ACLK]
connect_bd_net -net S_AXI_HP0_FPD_M00_AXIS_TVALID [get_bd_pins axi_dma_0/s_axis_x2] [get_bd_pins M_AXI_HPM0_FPD/M00_AXIS_TVALID]
connect_bd_net -net S_AXI_HP0_FPD_M01_AXIS_TVALID [get_bd_pins axi_dma_1/s_axis_x3] [get_bd_pins M_AXI_HPM0_FPD/M01_AXIS_TVALID]

# Agregar un xlconcat para las interrupciones de los DMA
add_ip -module_name xlconcat -path /home/user/ip/ [get_files /home/user/xilinx.com:ip:xlconcat_rtl:2.1/xlconcat.xmp]
set_property CONFIG.NUM_PORTS 4 [get_bd_cells xlconcat]

connect_bd_net -net pl_ps_irq0 [get_bd_pins conmutador_axi/pl_ps_irq] [get_bd_pins xlconcat/In[3]]

# Asignar direcciones a los componentes
assign_bd_address -tree {zynq_ultra_ps_e/PL} -range 0x00000000 0xFFFFFFFF

# Validar el diseño
validate_bd_design
