set_param general.maxThreads 4

# Comprueba si el proyecto ya existe y lo abre
if {[file exists "kv260_design.xpr"]} {
    open_project kv260_design
} else {
    create_project -name kv260_design -part xck26-sfvc784-2LV-c -force
}

# Crea un bloque PS zynq_ultra_ps_e con el preset de la placa
create_bd_design -name ps_zynq_ultra_ps_e
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0_100M -instance mig7s_clk_wiz_0/clk_wiz_0 -filter IP
apply_bd_automation -interface axi4 -name auto_generated_mig7s_axi_intercon_in1 -instance mig7s_axi_intercon_in1 -filter IP

# Crea un bloque AXI SmartConnect
create_bd_design -name dvi_patron_axi_smartconnect
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0_100M -instance mig7s_clk_wiz_0/clk_wiz_0 -filter IP

# Crea un bloque Processor System Reset
create_bd_design -name psr_standalone
apply_bd_automation -interface rst -name auto_generated_psr_standalone_rst -instance psr_standalone/rst -filter IP

# Crea un bloque Clocking Wizard (clk_wiz 6.0)
create_bd_design -name clk_wiz_pixel clocks
apply_bd_automation -interface clk -name auto_generated_clk_wiz_100M -instance clk_wiz_pixel/clk_wiz_100M -filter IP
assign_bd_address clk_wiz_pixel/clk_wiz_100M/M_AXI_HPM0_FPD

# Crea un bloque libro-fpga:libro:dvi_patron_axi:1.0 con el repositorio como primer argumento
create_bd_design -name dvi_patron_axi
apply_bd_automation -interface clk -name auto_generated_mig7s_clk_wiz_0_100M -instance mig7s_clk_wiz_0/clk_wiz_0 -filter IP
assign_bd_address dvi_patron_axi/s_axi

# Conecta los bloques
connect_bd_netlist -design ps_zynq_ultra_ps_e
connect_bd_netlist -design clk_wiz_pixel clocks
connect_bd_netlist -design dvi_patron_axi_smartconnect
connect_bd_netlist -design dvi_patron_axi

# Valida el diseño
validate_bd_design -design ps_zynq_ultra_ps_e
