// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 25b-adc-paralelo: «Interfaz de ADC paralelo» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module adc_paralelo_wb #(
    parameter DIV = 2,
    parameter BINARIO = 1
) (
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
    output wire [15:0]   source_muestra_data,
    output wire          source_muestra_valid,
    input  wire          source_muestra_ready,
    output wire [15:0]   source_suma_data,
    output wire          source_suma_valid,
    input  wire          source_suma_ready,
    output wire          irq,
    input  wire [11:0]   d_adc,
    input  wire          otr,
    output wire          adc_clk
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
    adc_paralelo_ip #(.DIV(DIV), .BINARIO(BINARIO)) ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .m_muestra_valid(source_muestra_valid), .m_muestra_ready(source_muestra_ready),
        .m_muestra_data(source_muestra_data), .m_suma_valid(source_suma_valid),
        .m_suma_ready(source_suma_ready), .m_suma_data(source_suma_data), .irq(irq), .d_adc(d_adc),
        .otr(otr), .adc_clk(adc_clk)
    );
endmodule
