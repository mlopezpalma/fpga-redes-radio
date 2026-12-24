// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 39b-svpwm: «Modulación vectorial SVPWM trifásica» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module svpwm_wb (
    input  wire          clk,
    input  wire          rst,   // síncrono, alto
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [1:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output reg  [31:0]   wb_dat_o,
    output reg           wb_ack_o,
    output reg           wb_err_o,
    input  wire [31:0]   sink_v_data,
    input  wire          sink_v_valid,
    output wire          sink_v_ready,
    output wire [39:0]   source_c_data,
    output wire          source_c_valid,
    input  wire          source_c_ready,
    output wire          irq,
    output wire          pwm_a,
    output wire          pwm_b,
    output wire          pwm_c,
    output wire [10:0]   portadora
);
    wire clk_i = clk;
    wire rst_i = rst;
    wire          wr_en, wr_err, rd_err;
    wire [1:0]    wr_idx, rd_idx;
    wire [31:0]   wr_data, rd_data;
    wire [3:0]    wr_strb;
    wire acceso = wb_cyc_i & wb_stb_i & ~wb_ack_o & ~wb_err_o;
    assign wr_en = acceso & wb_we_i;
    assign wr_idx = wb_adr_i;
    assign wr_data = wb_dat_i;
    assign wr_strb = wb_sel_i;
    assign rd_idx = wb_adr_i;
    always @(posedge clk) begin
        if (rst_i) begin
            wb_ack_o <= 1'b0; wb_err_o <= 1'b0; wb_dat_o <= 32'd0;
        end else begin
            wb_ack_o <= acceso & ~(wb_we_i ? wr_err : rd_err);
            wb_err_o <= acceso & (wb_we_i ? wr_err : rd_err);
            if (acceso & ~wb_we_i) wb_dat_o <= rd_data;
        end
    end
    svpwm_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_v_valid(sink_v_valid), .s_v_ready(sink_v_ready), .s_v_data(sink_v_data),
        .m_c_valid(source_c_valid), .m_c_ready(source_c_ready), .m_c_data(source_c_data), .irq(irq),
        .pwm_a(pwm_a), .pwm_b(pwm_b), .pwm_c(pwm_c), .portadora(portadora)
    );
endmodule
