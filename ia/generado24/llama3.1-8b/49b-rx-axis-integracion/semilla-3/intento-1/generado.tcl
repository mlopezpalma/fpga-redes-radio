# Establecer el número máximo de hilos a utilizar
set_param general.maxThreads 4

# Crear un bloque Zynq UltraScale+ PS/ECP5 con el preset de la placa KV260
create_bd_design -name kv260_design
add_files -norecurse /path/to/xck26-sfvc784-2LV-c/board_part.xmk
add_files -norecurse /path/to/xilinx.com:kv260_som:part0:1.4

# Configurar la M_AXI_HPM0_FPD a 32 bits
set_property -dict [list CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_intf_pins M_AXI_HPM0_FPD]

# Configurar el reloj pl_clk0 a 100 MHz
set_property -dict [list CONFIG.PL_CLK0_FREQ {100000000}] [get_bd_pins pl_clk0]

# Crear un procesador de reset para el PS
proc_sys_reset ps_reset

# Conectar el PS con los esclavos AXI4-Lite mediante smartconnect
smartconnect -from ps_s_axi_hp0 FPD -to M_AXI_HPM0_FPD
smartconnect -from ps_ps_irq0 FPD -to pl_ps_irq0

# Agregar la IP libro-fpga:libro:rx_axis_axi:1.0 a la diseño
add_ip -name rx_axis_axi -library libro-fpga:libro -ref rx_axis_axi -version 1.0 -dir /path/to/ip/repo/rx_axis_axi

# Configurar los parámetros de la IP rx_axis_axi
set_property -dict [list CONFIG.M_AXIS_WIDTH {32} CONFIG.S_AXIS_WIDTH {32}] [get_bd_intf_pins m_axis]
set_property -dict [list CONFIG.S_AXI_WIDTH {32}] [get_bd_intf_pins s_axi]

# Conectar el m_axis de la IP rx_axis_axi con el S_AXIS_S2MM del DMA
smartconnect -from m_axis FPD -to S_AXIS_S2MM

# Agregar la IP axi_dma sin Scatter Gather solo con S2MM a la diseño
add_ip -name axi_dma -library xilinx.com:ip:axi_dma_r5:r5.1 -dir /path/to/ip/repo/axi_dma

# Configurar los parámetros de la IP axi_dma
set_property -dict [list CONFIG.M_AXI_S2MM_WIDTH {32}] [get_bd_intf_pins M_AXI_S2MM]
set_property -dict [list CONFIG.S_AXI_HP0_FPD_WIDTH {32} CONFIG.S_AXI_LITE_WIDTH {32}] [get_bd_intf_pins S_AXI_HP0_FPD S_AXI_LITE]

# Conectar el M_AXI_S2MM de la IP axi_dma con el S_AXI_HP0_FPD del PS
smartconnect -from M_AXI_S2MM FPD -to S_AXI_HP0_FPD

# Conectar el S_AXI_LITE de la IP axi_dma con el smartconnect de control
smartconnect -from S_AXI_LITE FPD -to ps_s_axi_hp0

# Crear un xlconcat para combinar los interruptores del DMA y el PS
add_bd_cell -type xlconcat -name s2mm_introut_concat
set_property -dict [list CONFIG.NUM_PORTS {2}] [get_bd_cells s2mm_introut_concat]

# Conectar el s2mm_introut de la IP axi_dma con el xlconcat
smartconnect -from s2mm_introut FPD -to s2mm_introut_concat

# Conectar el xlconcat con el pl_ps_irq0 del PS
smartconnect -from s2mm_introut_concat -to pl_ps_irq0

# Sacar los conduits a puertos externos
set_property -dict [list CONFIG.D_R_WIDTH {32} CONFIG.FR_R_WIDTH {32}] [get_bd_pins d_r fr_r]
set_property -dict [list CONFIG.D_F_WIDTH {32} CONFIG.FR_F_WIDTH {32}] [get_bd_pins d_f fr_f]

# Asignar direcciones a las interfaces
assign_bd_address

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -flow xflow -lint warning -noxo
