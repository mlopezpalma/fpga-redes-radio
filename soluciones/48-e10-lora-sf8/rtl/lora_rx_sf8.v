// Ejercicio 43.10: el demodulador de 48b con SF = 8 (256 chips por símbolo).
// Solo cambian los parámetros: la tabla del chirp y la FFT de 256 puntos.
module lora_rx_sf8 (
    input  wire               clk,
    input  wire               rst,
    input  wire               ent_val,
    input  wire signed [15:0] ent_re,
    input  wire signed [15:0] ent_im,
    output wire               sim_val,
    output wire [7:0]         sim,
    output wire [32:0]        pico
);
    lora_rx #(.SF(8), .TABLA("chirp_sf8.hex")) u (.clk(clk), .rst(rst),
        .ent_val(ent_val), .ent_re(ent_re), .ent_im(ent_im),
        .sim_val(sim_val), .sim(sim), .pico(pico));
endmodule
