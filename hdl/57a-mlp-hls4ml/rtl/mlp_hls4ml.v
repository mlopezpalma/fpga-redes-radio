// Envoltorio de la red 64-16-10 de hls4ml (rtl/hls/myproject.v): nombres y reset.
// Entran los 64 píxeles a la vez (5 bits cada uno) con x_valido; salen 10 logits
// (BZ bits con signo cada uno, el k en z[BZ*k +: BZ]) con z_valido.
module mlp_hls4ml #(
    parameter BZ = 21               // bits de cada logit: 2W + 5 con W = 8
) (
    input  wire           clk,
    input  wire           rst,      // síncrono, activo a nivel alto
    input  wire [319:0]   x,
    input  wire           x_valido,
    output wire           x_listo,  // la red acepta la entrada en este ciclo
    output wire [10*BZ-1:0] z,
    output wire           z_valido
);
    wire [9:0] v;
    myproject red (
        .ap_clk(clk), .ap_rst(rst), .ap_start(x_valido), .ap_done(), .ap_idle(),
        .ap_ready(x_listo), .x_ap_vld(x_valido), .x(x),
        .layer4_out_0(z[0*BZ +: BZ]), .layer4_out_0_ap_vld(v[0]),
        .layer4_out_1(z[1*BZ +: BZ]), .layer4_out_1_ap_vld(v[1]),
        .layer4_out_2(z[2*BZ +: BZ]), .layer4_out_2_ap_vld(v[2]),
        .layer4_out_3(z[3*BZ +: BZ]), .layer4_out_3_ap_vld(v[3]),
        .layer4_out_4(z[4*BZ +: BZ]), .layer4_out_4_ap_vld(v[4]),
        .layer4_out_5(z[5*BZ +: BZ]), .layer4_out_5_ap_vld(v[5]),
        .layer4_out_6(z[6*BZ +: BZ]), .layer4_out_6_ap_vld(v[6]),
        .layer4_out_7(z[7*BZ +: BZ]), .layer4_out_7_ap_vld(v[7]),
        .layer4_out_8(z[8*BZ +: BZ]), .layer4_out_8_ap_vld(v[8]),
        .layer4_out_9(z[9*BZ +: BZ]), .layer4_out_9_ap_vld(v[9])
    );
    assign z_valido = v[0];         // los diez válidos suben juntos
endmodule
