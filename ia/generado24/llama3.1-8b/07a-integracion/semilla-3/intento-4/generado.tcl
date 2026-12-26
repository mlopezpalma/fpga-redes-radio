set_param general.maxThreads 4

# Obtener las carpetas del repositorio de IP y la de salida desde los argumentos
set ip_repo_path [lindex $argv 0]
set output_path [lindex $argv 1]

# Crear un proyecto para xck26-sfvc784-2LV-c con board_part xilinx.com:kv260_som:part0:1.4
create_project kv260_design -part xck26-sfvc784-2LV-c

# Abrir el diseño de bloques kv260 con zynq_ultra_ps_e, proc_sys_reset y SmartConnect
set bd_file [file join $ip_repo_path kv260.bd]
if {[file exist $bd_file]} {
    open_bd_design $bd_file
} else {
    # Si no existe el archivo bd, crear un nuevo diseño de bloques con zynq_ultra_ps_e, proc_sys_reset y SmartConnect
    create_bd_design -name kv260_design
    make_wrapper -files [get_files ./kv260.bd] -rootfile kv260_design.bd
}

# Agregar libro-fpga:libro:suma_ventana_sv_axi:1.0 como suma_ventana_sv_0
apply_bd_automation -interface s_axi -name auto_generated_M00_AXI -type embedded -path /kv260/proc_sys_reset/smartconnect_0/M00_AXI -util {M_AXIS_MM2S [get_bd_addr_reg kv260/proc_sys_reset/smartconnect_0/M00_AXI/Data/reg_m_axis_mm2s]} -view

# Configurar suma_ventana_sv_0
set_property -dict [list CONFIG.SAXI_DATA_WIDTH {32} CONFIG.SAXI_AWUSER WIDTH 1 CONFIG.SAXI_ARUSER WIDTH 1 CONFIG.SAXI_WUSER WIDTH 1 CONFIG.SAXI_RUSER WIDTH 1] [get_bd_cells suma_ventana_sv_0]

# Agregar SmartConnect nuevo
apply_bd_automation -interface s_axi -name auto_generated_S00_AXI -type embedded -path /kv260/proc_sys_reset/smartconnect_0/S00_AXI -util {S_AXIS_S2MM [get_bd_addr_reg kv260/proc_sys_reset/smartconnect_0/S00_AXI/Data/reg_s_axis_s2mm]} -view

# Configurar SmartConnect nuevo
set_property -dict [list CONFIG.SAXI_DATA_WIDTH {32} CONFIG.SAXI_AWUSER WIDTH 1 CONFIG.SAXI_ARUSER WIDTH 1 CONFIG.SAXI_WUSER WIDTH 1 CONFIG.SAXI_RUSER WIDTH 1] [get_bd_cells smartconnect_0]

# Agregar axi_dma sin Scatter Gather
apply_bd_automation -interface s_axi -name auto_generated_M01_AXI -type embedded -path /kv260/proc_sys_reset/smartconnect_0/M01_AXI -util {M_AXIS_MM2S [get_bd_addr_reg kv260/proc_sys_reset/smartconnect_0/M01_AXI/Data/reg_m_axis_mm2s]} -view

# Configurar axi_dma
set_property -dict [list CONFIG.SAXI_DATA_WIDTH {16} CONFIG.SAXI_AWUSER WIDTH 1 CONFIG.SAXI_ARUSER WIDTH 1 CONFIG.SAXI_WUSER WIDTH 1 CONFIG.SAXI_RUSER WIDTH 1] [get_bd_cells axi_dma_0]

# Agregar S_AXI_LITE del DMA en el SmartConnect del PS
apply_bd_automation -interface s_axi -name auto_generated_M02_AXI -type embedded -path /kv260/proc_sys_reset/smartconnect_0/M02_AXI -util {S_AXI_LITE [get_bd_addr_reg kv260/proc_sys_reset/smartconnect_0/M02_AXI/Data/reg_s_axi_lite]} -view

# Configurar S_AXI_LITE del DMA
set_property -dict [list CONFIG.SAXI_DATA_WIDTH {32} CONFIG.SAXI_AWUSER WIDTH 1 CONFIG.SAXI_ARUSER WIDTH 1 CONFIG.SAXI_WUSER WIDTH 1 CONFIG.SAXI_RUSER WIDTH 1] [get_bd_cells smartconnect_0]

# Agregar interrupciones del DMA por xlconcat a pl_ps_irq0
apply_bd_automation -interface interrupt -name auto_generated_INT -type embedded -path /kv260/proc_sys_reset/smartconnect_0/M03_AXI -util {INT [get_bd_addr_reg kv260/proc_sys_reset/smartconnect_0/M03_AXI/Data/reg_int]} -view

# Configurar interrupciones del DMA
set_property -dict [list CONFIG.SAXI_DATA_WIDTH {32} CONFIG.SAXI_AWUSER WIDTH 1 CONFIG.SAXI_ARUSER WIDTH 1 CONFIG.SAXI_WUSER WIDTH 1 CONFIG.SAXI_RUSER WIDTH 1] [get_bd_cells smartconnect_0]

# Asignar direcciones
assign_bd_address -interface s_axi -addr_reg {kv260/proc_sys_reset/smartconnect_0/M00_AXI/Data/reg_m_axis_mm2s kv260/proc_sys_reset/smartconnect_0/S00_AXI/Data/reg_s_axis_s2mm}

# Validar diseño de bloques
validate_bd_design

# Configurar zynq_ultra_ps_e
set_property -dict [list CONFIG.PLS_CLK0_FREQ {100000000} CONFIG.M00_AXI_FPD_WIDTH {32}] [get_bd_cells zynq_ultra_ps_e_0]

# Guardar proyecto en la carpeta de salida
save_bd_design -path $output_path/kv260_design
