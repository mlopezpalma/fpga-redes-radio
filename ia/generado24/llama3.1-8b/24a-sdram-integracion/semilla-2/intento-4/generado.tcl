# Establecer la ruta del repositorio de IPs
set ip_dir [file normalize "${::env(VITIS_HOME)}/data/ip"]

# Si VITIS_HOME no está definida, usar la ruta predeterminada
if { ![info exists ::env(VITIS_HOME)] } {
    set ip_dir [file normalize "/opt/xilinx/Vitis/2024.2/data/ip"]
}

# Establecer la placa y el conjunto de herramientas
set PART "xck26-sfvc784-2LV-c"
set BOARD "xilinx.com:kv260_som:part0:1.4"

# Establecer los parámetros de diseño
set_param general.maxThreads 4

# Crear un bloque Zynq Ultra PS con la configuración deseada
create_bd_design -name my_design

# Agregar el bloque de SDRAM AXI a partir del libro FPGA
add_files [glob -nocomplain -directory ${ip_dir}/libro-fpga/libro/sdram_axi/1.0/sources/verilog/]

# Agregar el bloque Zynq Ultra PS E
make_bd_cell -type ip -reference xilinx.com:ip:zynq_ultra_ps_e:2.3 -name zynq_ultra_ps_e

# Conectar los reales de la IP de SDRAM AXI
connect_bd_net [get_bd_pins sdram_axi/s_axi] [get_bd_pins zynq_ultra_ps_e/PS_M_AXI_HPM0_FPD]
connect_bd_net [get_bd_pins sdram_axi/aclk] [get_bd_pins zynq_ultra_ps_e/pl_clk0]
connect_bd_net [get_bd_pins sdram_axi/aresetn] [get_bd_pins zynq_ultra_ps_e/pl_ps_reset_aresetn]

# Conectar los reales de la IP Zynq Ultra PS
connect_bd_net [get_bd_pins zynq_ultra_ps_e/M_AXI_HPM0_FPD] [get_bd_pins sdram_axi/s_axi]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/pl_clk0] [get_bd_pins sdram_axi/aclk]

# Crear un bloque AXI SmartConnect para conectar la SDRAM a la PS
create_bd_cell -type ip -reference xilinx.com:ip:axi_smartconnect:2.1 -name axi_smartconnect

# Conectar los reales del bloque AXI SmartConnect
connect_bd_net [get_bd_pins sdram_axi/s_axi] [get_bd_pins axi_smartconnect/S_AXI]
connect_bd_net [get_bd_pins zynq_ultra_ps_e/pl_ps_reset_aresetn] [get_bd_pins axi_smartconnect/aresetn]

# Crear un bloque de interrupción para conectar la IP a la PS
create_bd_cell -type ip -reference xilinx.com:ip:proc_sys_reset:5.0 -name interrupt

# Conectar los reales del bloque de interrupción
connect_bd_net [get_bd_pins sdram_axi/irq] [get_bd_pins interrupt/pl_ps_irq0]

# Asignar direcciones a los puertos externos de la SDRAM
assign_bd_address -tree /sd_dq_i -range 0x00000000 -base 0x40000000
assign_bd_address -tree /sd_dq_o -range 0x00000000 -base 0x40001000
assign_bd_address -tree /sd_dq_oe -range 0x00000000 -base 0x40002000

# Conectar los puertos externos de la SDRAM a los reales de la IP
connect_bd_net [get_bd_pins sdram_axi/sd_dq_i] [get_bd_pins zynq_ultra_ps_e/sd_dq_i]
connect_bd_net [get_bd_pins sdram_axi/sd_dq_o] [get_bd_pins zynq_ultra_ps_e/sd_dq_o]
connect_bd_net [get_bd_pins sdram_axi/sd_dq_oe] [get_bd_pins zynq_ultra_ps_e/sd_dq_oe]

# Conectar los reales de la IP a los puertos externos
connect_bd_net [get_bd_pins sdram_axi/s_axis_pet] [get_bd_pins zynq_ultra_ps_e/s_axis_pet]
connect_bd_net [get_bd_pins sdram_axi/m_axis_lec] [get_bd_pins zynq_ultra_ps_e/m_axis_lec]

# Configurar la frecuencia del reloj de la SDRAM
set_property -dict [list \
    CONFIG.PL_CLK0_FREQ_HZ {100000000} \
    CONFIG.S_AXI_FPD_WIDTH {32} \
] $zynq_ultra_ps_e

# Validar el diseño
validate_bd_design

# Aplicar la configuración de la placa
apply_board_preset -board $BOARD
