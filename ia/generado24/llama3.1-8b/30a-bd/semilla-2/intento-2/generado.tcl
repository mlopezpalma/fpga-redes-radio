set_param general.maxThreads 4

# Abrir proyecto existente o crear uno nuevo
open_project -reset_design kv260_design.xpr

# Crear diseño
create_bd_design -name kv260_design

# Crear PS zynq_ultra_ps_e con preset de la placa
create_bd_cell -type ip -vlnv xilinx.com:zynq_ultra_ps_e:1.0 zynq_ultra_ps_e_0
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_out0 -filter IP_FILT_CLK_OUT0 -param_slv {mig7s_clk_out0 pl_clk0} -param_master {pl_clk0}
apply_bd_automation -interface rst -name auto_generated_mig7s_rst -filter IP_FILT_RST -param_slv {mig7s_rst peripheral_aresetn} -param_master {peripheral_aresetn}

# Crear M_AXI_HPM0_FPD
create_bd_port -dir I -type axi_m -where {/ip0/M_AXI_HPM0_FPD/S_AXI/awaddr[31:0]} m_axi_hpm0_fpd_awaddr
create_bd_port -dir I -type axi_m -where {/ip0/M_AXI_HPM0_FPD/S_AXI/wrdata[31:0]} m_axi_hpm0_fpd_writedata
create_bd_port -dir I -type axi_m -where {/ip0/M_AXI_HPM0_FPD/S_AXI/burstcount[1:0]} m_axi_hpm0_fpd_burstcount
create_bd_port -dir O -type axi_m -where {/ip0/M_AXI_HPM0_FPD/S_AXI/arvalid} m_axi_hpm0_fpd_arvalid
create_bd_port -dir I -type axi_m -where {/ip0/M_AXI_HPM0_FPD/S_AXI/rready} m_axi_hpm0_fpd_rready

# Crear AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:axi:1.1 axi_smartconnect_0

# Crear libro-fpga:libro:i2s_axi:1.0 (maestro I2S)
create_bd_cell -type ip -vlnv libro-fpga:libro:i2s_axi:1.0 i2s_axi_0
set_property ip_repo_paths {/path/to/ip_repo} [get_files -all]

# Conectar conduits a puertos externos
connect_bd_net -net bclk_net [get_bd_ports bclk] [get_bd_pins libro-fpga:i2s_axi:1.0/bclk]
connect_bd_net -net lrck_net [get_bd_ports lrck] [get_bd_pins libro-fpga:i2s_axi:1.0/lrck]
connect_bd_net -net sd_out_net [get_bd_ports sd_out] [get_bd_pins libro-fpga:i2s_axi:1.0/sd_out]
connect_bd_net -net sd_in_net [get_bd_ports sd_in] [get_bd_pins libro-fpga:i2s_axi:1.0/sd_in]

# Crear AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:axi_dma:7.1 axi_dma_0

# Conectar M_AXIS_MM2S a s_axis_tx y S_AXIS_S2MM a m_axis_rx
connect_bd_net -net m_axis_mm2s_net [get_bd_pins libro-fpga:i2s_axi:1.0/s_axis_tx] [get_bd_pins xilinx.com:axi_dma:7.1/M_AXIS_MM2S]
connect_bd_net -net s_axis_s2mm_net [get_bd_pins libro-fpga:i2s_axi:1.0/m_axis_rx] [get_bd_pins xilinx.com:axi_dma:7.1/S_AXIS_S2MM]

# Crear xlconcat
create_bd_cell -type ip -vlnv xilinx.com:xlconcat:2.1 xlconcat_0

# Conectar irq y interrupciones del DMA a pl_ps_irq0
connect_bd_net -net irq_net [get_bd_pins libro-fpga:i2s_axi:1.0/irq] [get_bd_pins xilinx.com:zynq_ultra_ps_e:1.0/pl_ps_irq0]
connect_bd_net -net dma_irq_net [get_bd_pins xilinx.com:axi_dma:7.1/S_AXIS_S2MM_TREADY] [get_bd_pins xilinx.com:zynq_ultra_ps_e:1.0/pl_ps_irq0]

# Asignar direcciones
assign_bd_address -interface axi_m -offset 0x00000000 -range 0x10000000 m_axi_hpm0_fpd_awaddr

# Validar diseño
validate_bd_design

# Verificar que la IP esté en el mapa de M_AXI_HPM0_FPD
get_property SOURCE_INFO [get_files libro-fpga:libro:i2s_axi:1.0] > 0
