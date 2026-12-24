// PRBS31 (x^31 + x^28 + 1, ITU-T O.150), 16 bits por ciclo: el prbs de 36c
// con otros parámetros (ejercicio 10, cap. 36).
module prbs31 (
    input  wire        clk,
    input  wire        rst,
    input  wire        gen_en,
    input  wire        inyecta,
    output wire [15:0] gen,
    input  wire        chk_val,
    input  wire [15:0] chk,
    output wire [15:0] err_pal,
    output wire [31:0] errores
);
    prbs #(.N(31), .T(28), .W(16)) u (
        .clk(clk), .rst(rst), .gen_en(gen_en), .inyecta(inyecta), .gen(gen),
        .chk_val(chk_val), .chk(chk), .err_pal(err_pal), .errores(errores));
endmodule
