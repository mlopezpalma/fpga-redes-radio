module sd_lvds_r64(
    input wire clk,
    input wire rst,
    input wire comp,
    output reg signed [11:0] fb,
    output reg y_val
);
    parameter R = 64;
    parameter N = 2;
    parameter WOUT = 12;
    localparam B = 2 + 2*N;

    // Envoltorio de sd_lvds
    wire [B-1:0] bits;
    wire signed [WOUT-1:0] out;

    // Módulo sd_lvds (asumiendo que está definido en otro archivo)
    sd_lvds #(.R(R), .N(N), .WOUT(WOUT)) u_sd_lvds(
        .clk(clk),
        .rst(rst),
        .comp(comp),
        .bits(bits)
    );

    // CIC (Combinational Integrator and Compressor)
    assign out = bits[1] ? bits + 2 : bits;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fb <= 0;
            y_val <= 0;
        end else begin
            fb <= out;
            y_val <= comp & Bucle(fb, tension(out));
        end
    end

    // Función de cálculo de tensión
    function [11:0] tension(input signed [WOUT-1:0] y);
        return {12{y[WOUT-1]}};
    endfunction

    // Bucle de solución
    function bit Bucle(input signed [11:0] fb, input signed [11:0] tension_esperada);
        return (fb == tension_esperada);
    endfunction

endmodule
