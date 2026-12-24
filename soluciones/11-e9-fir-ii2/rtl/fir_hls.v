// Envoltorio del FIR que genera Vitis HLS (rtl/hls/fir.v): nombres y reset
// Entrada y salida en flujo con validez y listo (AXI4-Stream sin TLAST).
module fir_hls (
    input  wire        clk,
    input  wire        rst,       // síncrono, activo a nivel alto
    input  wire [15:0] x_dato,
    input  wire        x_valido,
    output wire        x_listo,
    output wire [15:0] y_dato,
    output wire        y_valido,
    input  wire        y_listo
);
    fir nucleo (
        .ap_clk(clk), .ap_rst_n(~rst),
        .x_TDATA(x_dato), .x_TVALID(x_valido), .x_TREADY(x_listo),
        .y_TDATA(y_dato), .y_TVALID(y_valido), .y_TREADY(y_listo)
    );
endmodule
