// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 39b-svpwm: «Modulación vectorial SVPWM trifásica» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module svpwm_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [1:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [31:0]   asi_v_data,
    input  wire          asi_v_valid,
    output wire          asi_v_ready,
    output wire [39:0]   aso_c_data,
    output wire          aso_c_valid,
    input  wire          aso_c_ready,
    output wire          ins_irq_irq,
    output wire          coe_pwm_a,
    output wire          coe_pwm_b,
    output wire          coe_pwm_c,
    output wire [10:0]   coe_portadora
);
    wire clk_i = clk;
    wire rst_i = reset;
    wire          wr_en, wr_err, rd_err;
    wire [1:0]    wr_idx, rd_idx;
    wire [31:0]   wr_data, rd_data;
    wire [3:0]    wr_strb;
    assign wr_en = avs_write;
    assign wr_idx = avs_address;
    assign wr_data = avs_writedata;
    assign wr_strb = avs_byteenable;
    assign rd_idx = avs_address;
    // fuera del mapa: se lee 0 y la escritura no hace nada (sin señal response)
    always @(posedge clk)
        if (avs_read) avs_readdata <= rd_data;
    svpwm_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_v_valid(asi_v_valid), .s_v_ready(asi_v_ready), .s_v_data(asi_v_data),
        .m_c_valid(aso_c_valid), .m_c_ready(aso_c_ready), .m_c_data(aso_c_data), .irq(ins_irq_irq),
        .pwm_a(coe_pwm_a), .pwm_b(coe_pwm_b), .pwm_c(coe_pwm_c), .portadora(coe_portadora)
    );
endmodule
