// 21-e10 (solución de 21a): el periférico con CTRL.POL.
// pwm_regs (generado desde registros.yaml) + pwm_nucleo (a mano).
// Los nombres s_axi_* y los atributos X_INTERFACE_* dejan que el
// empaquetador de Vivado infiera la interfaz AXI4-Lite, el reloj, el reset
// y la interrupción; Platform Designer los declara en quartus/*_hw.tcl.
module pwm_axil (
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi, ASSOCIATED_RESET rst" *)
    input  wire        clk,
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_HIGH" *)
    input  wire        rst,
    input  wire [5:0]  s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,
    output wire [1:0]  s_axi_bresp,
    output wire        s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [5:0]  s_axi_araddr,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output wire        s_axi_rvalid,
    input  wire        s_axi_rready,
    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire        irq,
    output wire [3:0]  pwm_o
);
    wire        en, irq_en, fin, fin_set;
    wire [7:0]  presc;
    wire [3:0]  pol;
    wire [15:0] periodo, cuenta, cmp0, cmp1, cmp2, cmp3;

    pwm_regs regs (
        .clk(clk), .rst(rst),
        .s_axi_awaddr(s_axi_awaddr), .s_axi_awvalid(s_axi_awvalid),
        .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb),
        .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid),
        .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arvalid(s_axi_arvalid),
        .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready),
        .ctrl_en(en), .ctrl_irq_en(irq_en), .ctrl_presc(presc),
        .ctrl_pol(pol),
        .estado_fin_set(fin_set), .estado_fin(fin),
        .periodo(periodo), .cuenta(cuenta),
        .cmp0(cmp0), .cmp1(cmp1), .cmp2(cmp2), .cmp3(cmp3));

    pwm_nucleo #(.W(16)) nucleo (
        .clk(clk), .rst(rst), .en(en), .presc(presc), .pol(pol), .periodo(periodo),
        .cmp0(cmp0), .cmp1(cmp1), .cmp2(cmp2), .cmp3(cmp3),
        .cuenta(cuenta), .fin_set(fin_set), .pwm_o(pwm_o));

    // nivel alto mientras FIN siga a 1 y la interrupción esté habilitada
    assign irq = irq_en & fin;
endmodule
