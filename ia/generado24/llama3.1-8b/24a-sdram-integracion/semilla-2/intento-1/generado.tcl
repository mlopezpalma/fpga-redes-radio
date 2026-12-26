# Establecer la ruta del repositorio de IPs
set ip_dir [file normalize "${VIVADO_HOME}/data/ip"]

# Establecer la placa y el conjunto de herramientas
set PART "xck26-sfvc784-2LV-c"
set BOARD "xilinx.com:kv260_som:part0:1.4"

# Establecer los parámetros de diseño
set_param general.maxThreads 4

# Crear un bloque Zynq Ultra PS con la configuración deseada
create_bd_design -name my_design
add_files [glob -nocomplain -directory ${ip_dir}/libro-fpga/libro/sdram_axi/1.0/sources/verilog/]

# Agregar el bloque de SDRAM AXI a partir del libro FPGA
make_bd_cell -type ip -reference libro-fpga:libro:sdram_axi:1.0 -name sdram_axi

# Conectar los reales de la IP de SDRAM AXI
connect_bd_net [get_bd_pins sdram_axi/s_axi] [get_bd_pins my_design/PS_M_AXI_HPM0_FPD]
connect_bd_net [get_bd_pins sdram_axi/aclk] [get_bd_pins my_design/pl_clk0]
connect_bd_net [get_bd_pins sdram_axi/aresetn] [get_bd_pins my_design/pl_ps_reset_aresetn]

# Conectar los reales de la IP Zynq Ultra PS
connect_bd_net [get_bd_pins my_design/M_AXI_HPM0_FPD] [get_bd_pins sdram_axi/s_axi]
connect_bd_net [get_bd_pins my_design/pl_clk0] [get_bd_pins sdram_axi/aclk]

# Crear un bloque AXI SmartConnect para conectar la SDRAM a la PS
create_bd_cell -type ip -reference xilinx.com:board_xilinx_kv260_som:1.4 -name axi_smartconnect

# Conectar los reales del bloque AXI SmartConnect
connect_bd_net [get_bd_pins sdram_axi/s_axi] [get_bd_pins axi_smartconnect/S_AXI]
connect_bd_net [get_bd_pins my_design/pl_ps_reset_aresetn] [get_bd_pins axi_smartconnect/aresetn]

# Crear un bloque de interrupción para conectar la IP a la PS
create_bd_cell -type ip -reference xilinx.com:board_xilinx_kv260_som:1.4 -name interrupt

# Conectar los reales del bloque de interrupción
connect_bd_net [get_bd_pins sdram_axi/irq] [get_bd_pins interrupt/pl_ps_irq0]

# Asignar direcciones a los puertos externos de la SDRAM
assign_bd_address -tree /sd_dq_i -range 0x00000000 -base 0x40000000
assign_bd_address -tree /sd_dq_o -range 0x00000000 -base 0x40001000
assign_bd_address -tree /sd_dq_oe -range 0x00000000 -base 0x40002000

# Conectar los puertos externos de la SDRAM a los reales de la IP
connect_bd_net [get_bd_pins sdram_axi/sd_dq_i] [get_bd_pins my_design/sd_dq_i]
connect_bd_net [get_bd_pins sdram_axi/sd_dq_o] [get_bd_pins my_design/sd_dq_o]
connect_bd_net [get_bd_pins sdram_axi/sd_dq_oe] [get_bd_pins my_design/sd_dq_oe]

# Conectar los reales de la IP a los puertos externos
connect_bd_net [get_bd_pins sdram_axi/s_axis_pet] [get_bd_pins my_design/s_axis_pet]
connect_bd_net [get_bd_pins sdram_axi/m_axis_lec] [get_bd_pins my_design/m_axis_lec]

# Validar el diseño
validate_bd_design

# Aplicar la configuración de la placa
apply_board_preset -board $BOARD
