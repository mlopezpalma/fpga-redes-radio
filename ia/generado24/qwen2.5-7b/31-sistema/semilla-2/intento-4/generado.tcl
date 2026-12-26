set_param general.maxThreads 4
create_project -force kv260_system kv260_system -part xck26-sfvc784-2LV-c

# Leer las IP desde el primer argumento del script
read_ip [lindex $argv 0]/libro-fpga/libro/pdm_pcm_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/fir_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/eco_axi/1.0.xci
read_ip [lindex $argv 0]/libro-fpga/libro/sonometro_axi/1.0.xci

# Crear el diseño de bloques
create_bd_design kv260_system

set aclk [get_bd_pins /kv260_system/pl_clk0]
set aresetn [get_bd_pins /kv260_system/pl_reset0/peripheral_aresetn]

# PDM PCM AXI
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/pdm_pcm_axi:1.0 pdm_pcm_axi_0
connect_bd_intf_net [get_bd_intf_pins pdm_pcm_axi_0/m_axis_y] [get_bd_intf_pins kv260_system/s_axi_pdm_pcm]

# FIR AXI
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/fir_axi:1.0 fir_axi_0
connect_bd_intf_net [get_bd_intf_pins fir_axi_0/m_axis_y] [get_bd_intf_pins kv260_system/s_axi_fir]

# ECO AXI
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/eco_axi:1.0 eco_axi_0
connect_bd_intf_net [get_bd_intf_pins eco_axi_0/m_axis_y] [get_bd_intf_pins kv260_system/s_axi_eco]

# SONOMETRO AXI
create_bd_cell -type ip -vlnv [lindex $argv 0]/libro-fpga/libro/sonometro_axi:1.0 sonometro_axi_0
connect_bd_intf_net [get_bd_pins sonometro_axi_0/m_axis_nivel] [get_bd_intf_pins kv260_system/s_axi_sonometro]
set_property interrupt_type Level [get_bd_ports /sonometro_axi_0/irq]

# Conectar señales
connect_bd_net [get_bd_pins pdm_pcm_axi_0/aclk] $aclk
connect_bd_net [get_bd_pins pdm_pcm_axi_0/aresetn] $aresetn
connect_bd_net [get_bd_pins fir_axi_0/aclk] $aclk
connect_bd_net [get_bd_pins fir_axi_0/aresetn] $aresetn
connect_bd_net [get_bd_pins eco_axi_0/aclk] $aclk
connect_bd_net [get_bd_pins eco_axi_0/aresetn] $aresetn
connect_bd_net [get_bd_pins sonometro_axi_0/aclk] $aclk
connect_bd_net [get_bd_pins sonometro_axi_0/aresetn] $aresetn

# Conectar AXI SmartConnect
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 sc_0
set_property C_NUM_SI 3 [get_bd_cells sc_0]
set_property C_NUM_MI 1 [get_bd_cells sc_0]
connect_bd_intf_net [get_bd_intf_pins pdm_pcm_axi_0/s_axi] [get_bd_intf_pins sc_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins fir_axi_0/s_axi] [get_bd_intf_pins sc_0/S01_AXI]
connect_bd_intf_net [get_bd_intf_pins eco_axi_0/s_axi] [get_bd_intf_pins sc_0/S02_AXI]

# Conectar AXI SmartConnect al Sistema de Procesador
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.3 zynq_ultra_ps_e_0
set_property CONFIG.PSU_VERSION 1 [get_bd_cells zynq_ultra_ps_e_0]
apply_bd_automation -rule xilinx.com:bd_templating:processor:1.0 -config {has_debug false has_memory false} [get_bd_cells zynq_ultra_ps_e_0]
connect_bd_intf_net [get_bd_intf_pins sc_0/M00_AXI] [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD]
set_property RANGE 32BITWide [get_bd_intf_pins sc_0/M00_AXI]

# Conectar interrupciones
create_bd_pin -dir O -type interrupt pl_ps_irq0
create_bd_pin -dir R -type reset peripheral_aresetn
xlconcat_0 [get_bd_pins sonometro_axi_0/irq] [get_bd_pins pdm_pcm_axi_0/irq]
connect_bd_net [get_bd_pins xlconcat_0/dout] [get_bd_pin pl_ps_irq0]

# Conectar conexiones externas
make_bd_intf_pins_external [get_bd_intf_pins zynq_ultra_ps_e_0/pl_clk0]
set_property CONFIG.FREQ_HZ 100000000 [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_DATA_0]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_DATA_1]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_DATA_2]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_DATA_3]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_ADDR]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_WSTRB]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_BE]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_CSW]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_BE]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_WDATA]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_RDATA]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_ARADDR]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_RSTRB]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_B]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_WVALID]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_ARVALID]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_RREADY]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_BREADY]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_WREADY]
make_bd_pin_external [get_bd_pins sc_0/M00_ASI_ARREADY]

# Asignar direcciones
assign_bd_address [get_bd_addr_segs /sc_0/S00_AXI/Reg] -range 32 -offset 0x40000000

validate_bd_design
