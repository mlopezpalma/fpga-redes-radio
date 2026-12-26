set_param general.maxThreads 4

# Abrir o crear un nuevo proyecto en Vivado
if {[file exists ./KV260_Design/KV260_Design.xpr]} {
  open_project ./KV260_Design/KV260_Design.xpr
} else {
  create_project -name KV260_Design -part xck26-sfvc784-2LV-c -force -dir ./KV260_Design
}

# Crear el PS zynq_ultra_ps_e con el preset de la placa
create_bd_design -name ps_zynq_ultra_ps_e
apply_bd_automation -interface clk -name auto_enabled_clk_wiz -param_name xclk -param assoc_pl_clk0 pl_clk0
apply_bd_automation -interface rst -name auto_generated_pr_srst_rst -param_name peripheral_aresetn

# Crear el M_AXI_HPM0_FPD de 32 bits y pl_clk0 a 100 MHz
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:aximm_RTL:1.0 M_AXI_HPM0_FPD

# Crear el AXI SmartConnect
create_bd_cell -type ip -vlnv libro-fpga:libro:smartconnect:1.0 smartconnect_0
apply_bd_automation -interface axi4 -name auto_conduit_m00_axi_m -param_name M_AXI_HPM0_FPD
apply_bd_automation -interface axi4 -name auto_conduit_s00_axi_s -param_name S_AXI_HP0_FPD

# Crear el Processor System Reset por apply_bd_automation
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 ps7_reset_1
apply_bd_automation -interface rst -name auto_generated_pr_srst_rst -param_name peripheral_aresetn

# Crear el AXI DMA (axi_dma 7.1, sin scatter-gather, MM2S y S2MM de 16 bits)
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma:7.1 axidma_0
apply_bd_automation -interface axis -name auto_conduit_m00_axis_m -param_name M_AXIS_MM2S
apply_bd_automation -interface axis -name auto_conduit_s00_axis_s -param_name S_AXIS_S2MM

# Crear el registro del DMA y la IP en M_AXI_HPM0_FPD
create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:aximm_RTL:1.0 axidma_0_M_AXI_MM2S
apply_bd_automation -interface axi4 -name auto_conduit_m00_axi_m -param_name M_AXI_HPM0_FPD

# Crear el xlconcat para conectar mm2s_introut y s2mm_introut a pl_ps_irq0
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0
apply_bd_automation -interface axi4 -name auto_conduit_m00_axi_m -param_name M_AXI_HPM0_FPD

# Conectar los maestros del DMA a S_AXI_HP0_FPD mediante otro SmartConnect
create_bd_cell -type ip -vlnv libro-fpga:libro:smartconnect:1.0 smartconnect_1
apply_bd_automation -interface axi4 -name auto_conduit_m00_axi_m -param_name M_AXI_HPM0_FPD

# Conectar el registro del DMA y la IP en M_AXI_HPM0_FPD
apply_bd_automation -interface axi4 -name auto_conduit_m00_axi_m -param_name M_AXI_HPM0_FPD

# Validar el diseño sin errores
validate_bd_design

# Asignar la dirección del DMA en M_AXI_HPM0_FPD
assign_bd_address -target_name /ps_zynq_ultra_ps_e/M_AXI_HPM0_FPD -target_offset 0x80000000

# Verificar que la IP esté en el mapa de M_AXI_HPM0_FPD
get_property TARGET_NAME [get_bd_intf_pins M_AXI_HPM0_FPD]
if {[string match "*libro-fpga:libro:fir_axi:*" $TARGET_NAME]} {
  assign_bd_address -target_name /ps_zynq_ultra_ps_e/M_AXI_HPM0_FPD -target_offset 0x80000000
}

# Guardar el diseño en un archivo
save_bd_design
