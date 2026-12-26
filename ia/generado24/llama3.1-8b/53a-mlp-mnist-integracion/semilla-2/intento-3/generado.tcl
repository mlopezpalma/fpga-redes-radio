# Abrir un proyecto existente o crear uno nuevo
create_project kv260_design -part xck26-sfvc784-2LV-c

# Establecer parámetros generales
set_param general.maxThreads 4

# Crear una instancia del bloque zynq_ultra_ps_e con el preset de la placa
create_bd_design -name my_design
add_files [glob -nocomplain -directory ./srcs/verilog/hw designs/zynq_ultra_ps_e/xilinx.com:kv260_som:part0:1.4]

# Configurar parámetros del bloque zynq_ultra_ps_e
set_property -dict [list CONFIG.PARALLEL_AXI_PORTS {1} CONFIG.M_AXI_HPM0_FPD_WIDTH {32}] [get_bd_cells /zynq_ultra_ps_e_0]
set_property -dict [list CONFIG.pl_clk0 {100MHz}] [get_bd_pins /pl_clk0]
set_property -dict [list CONFIG.pl_ps_irq0 {1}] [get_bd_pins /pl_ps_irq0]

# Agregar la IP libro-fpga:libro:mlp_axi:1.0
add_files [glob -nocomplain -directory ./srcs/verilog/hw ip/libro-fpga/libro/mlp_axi.xpfm]
create_bd_cell -type ip -vlnv libro-fpga:libro:mlp_axi:1.0 mlp_axi_0
set_property -dict [list CONFIG.S_AXIS_IMG_WIDTH {64} CONFIG.M_AXIS_C_WIDTH {40}] [get_bd_cells /mlp_axi_0]

# Agregar la IP axi_dma sin Scatter Gather
add_files [glob -nocomplain -directory ./srcs/verilog/hw ip/xilinx.com:ip:axidma_r5:1.2]
create_bd_cell -type ip -vlnv xilinx.com:ip:axidma_r5:1.2 axi_dma_0
set_property -dict [list CONFIG.MM2S_DATA_WIDTH {64} CONFIG.S2MM_DATA_WIDTH {64}] [get_bd_cells /axi_dma_0]

# Agregar un axis_subset_converter para pasar de 5 a 8 bytes y poner tlast en cada palabra
add_files [glob -nocomplain -directory ./srcs/verilog/hw ip/xilinx.com:ip:axis_subset_converter_v2:2.1]
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter_v2:2.1 axis_subset_converter_0
set_property -dict [list CONFIG.TDATA_WIDTH {5} CONFIG.TVALID_WIDTH {8}] [get_bd_cells /axis_subset_converter_0]

# Conectar la IP axi_dma al mlp_axi y al S_AXI_HP0_FPD
connect_bd_net [get_bd_pins /axi_dma_0/MM2S_S_AXIS_TDATA] [get_bd_pins /mlp_axi_0/S_AXIS_IMG_TDATA]
connect_bd_net [get_bd_pins /axis_subset_converter_0/M_AXIS_TDATA] [get_bd_pins /axi_dma_0/S2MM_M_AXIS_TDATA]

# Agregar un smartconnect para conectar los datos entre el PS y los esclavos AXI4-Lite
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.5 smartconnect_0
set_property -dict [list CONFIG.AXI_CLK_FREQ {100MHz}] [get_bd_cells /smartconnect_0]
connect_bd_net [get_bd_pins /zynq_ultra_ps_e_0/M_AXI_HP0_FPD] [get_bd_pins /smartconnect_0/S_AXI_HP0_FPD]

# Conectar la IP axi_dma al smartconnect
connect_bd_net [get_bd_pins /axi_dma_0/MM2S_M_AXIS_TDATA] [get_bd_pins /smartconnect_0/M_AXI_HP0_FPD]
connect_bd_net [get_bd_pins /axis_subset_converter_0/M_AXIS_TLAST] [get_bd_pins /smartconnect_0/M_AXI_HP0_FPD]

# Agregar un xlconcat para combinar los intrus de la IP
add_files [glob -nocomplain -directory ./srcs/verilog/hw ip/xilinx.com:ip:xlconcat:2.1]
create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0

# Conectar los intrus de la IP
connect_bd_net [get_bd_pins /axi_dma_0/MM2S_INTROUT] [get_bd_pins /xlconcat_0/In0]
connect_bd_net [get_bd_pins /mlp_axi_0/m_axis_c_tvalid] [get_bd_pins /xlconcat_0/In1]
connect_bd_net [get_bd_pins /axi_dma_0/S2MM_INTROUT] [get_bd_pins /xlconcat_0/In2]

# Conectar el xlconcat al pl_ps_irq0
connect_bd_net [get_bd_pins /zynq_ultra_ps_e_0/pl_ps_irq0] [get_bd_pins /xlconcat_0/Dout]

# Asignar direcciones a las IP
assign_bd_address -tree {/axi_dma_0/MM2S_S_AXI {0x40000000} /axi_dma_0/S2MM_M_AXI {0x80000000} /mlp_axi_0/S_AXIS_IMG {0xC0000000} /mlp_axi_0/M_AXIS_C {0xD0000000}}

# Validar el diseño sin errores ni avisos críticos
validate_bd_design -fix_errors -lint_only warning
