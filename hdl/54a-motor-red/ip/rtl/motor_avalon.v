// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 54a-motor-red: «Motor de red densa programable» con Avalon-MM (avs) y Avalon-ST (asi entra, aso sale).
// Avalon-MM con direcciones de palabra y readLatency 1; para Platform Designer: quartus/*_hw.tcl.
module motor_avalon (
    input  wire          clk,
    input  wire          reset,   // síncrono, alto
    input  wire [2:0]    avs_address,
    input  wire          avs_read,
    input  wire          avs_write,
    input  wire [31:0]   avs_writedata,
    input  wire [3:0]    avs_byteenable,
    output reg  [31:0]   avs_readdata,
    input  wire [63:0]   asi_img_data,
    input  wire          asi_img_valid,
    output wire          asi_img_ready,
    output wire [39:0]   aso_c_data,
    output wire          aso_c_valid,
    input  wire          aso_c_ready,
    output wire          ins_irq_irq,
    output wire          coe_mem_pide,
    output wire [19:0]   coe_mem_dir,
    output wire [7:0]    coe_mem_lon,
    input  wire          coe_mem_acepta,
    input  wire          coe_mem_val,
    input  wire [63:0]   coe_mem_dato
);
    wire clk_i = clk;
    wire rst_i = reset;
    wire          wr_en, wr_err, rd_err;
    wire [2:0]    wr_idx, rd_idx;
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
    motor_ip ip (
        .clk(clk_i), .rst(rst_i), .wr_en(wr_en), .wr_idx(wr_idx), .wr_data(wr_data),
        .wr_strb(wr_strb), .wr_err(wr_err), .rd_idx(rd_idx), .rd_data(rd_data), .rd_err(rd_err),
        .s_img_valid(asi_img_valid), .s_img_ready(asi_img_ready), .s_img_data(asi_img_data),
        .m_c_valid(aso_c_valid), .m_c_ready(aso_c_ready), .m_c_data(aso_c_data), .irq(ins_irq_irq),
        .mem_pide(coe_mem_pide), .mem_dir(coe_mem_dir), .mem_lon(coe_mem_lon),
        .mem_acepta(coe_mem_acepta), .mem_val(coe_mem_val), .mem_dato(coe_mem_dato)
    );
endmodule
