// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 54a-motor-red: «Motor de red densa programable» con Wishbone B4 clásico y flujos valid/ready/first/last de LiteX (sink entra, source sale).
// Wishbone con direcciones de palabra; ack o err un ciclo después.
module motor_wb (
    input  wire          clk,
    input  wire          rst,   // síncrono, alto
    input  wire          wb_cyc_i,
    input  wire          wb_stb_i,
    input  wire          wb_we_i,
    input  wire [2:0]    wb_adr_i,
    input  wire [3:0]    wb_sel_i,
    input  wire [31:0]   wb_dat_i,
    output reg  [31:0]   wb_dat_o,
    output reg           wb_ack_o,
    output reg           wb_err_o,
    input  wire [63:0]   sink_img_data,
    input  wire          sink_img_valid,
    output wire          sink_img_ready,
    output wire [39:0]   source_c_data,
    output wire          source_c_valid,
    input  wire          source_c_ready,
    output wire          irq,
    output wire          mem_pide,
    output wire [19:0]   mem_dir,
    output wire [7:0]    mem_lon,
    input  wire          mem_acepta,
    input  wire          mem_val,
    input  wire [63:0]   mem_dato
);
    wire clk_i = clk;
    wire rst_i = rst;
    wire          wr_en, wr_err, rd_err;
    wire [2:0]    wr_idx, rd_idx;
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
    motor_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_img_valid(sink_img_valid), .s_img_ready(sink_img_ready), .s_img_data(sink_img_data),
        .m_c_valid(source_c_valid), .m_c_ready(source_c_ready), .m_c_data(source_c_data), .irq(irq),
        .mem_pide(mem_pide), .mem_dir(mem_dir), .mem_lon(mem_lon), .mem_acepta(mem_acepta),
        .mem_val(mem_val), .mem_dato(mem_dato)
    );
endmodule
