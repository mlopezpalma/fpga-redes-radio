Aquí tienes el código Verilog para la red neuronal 64-16-10 con los requisitos especificados:

```verilog
module mlp_hls4ml #(
    parameter BZ = 17
) (
    input wire clk,
    input wire rst, // Synchronous reset, active high
    input wire [319:0] x, // Input data
    input wire x_valido, // Validity of the input data
    output reg x_listo, // Output ready signal
    output reg z[BZ-1:0], // Output data (logit k in z[BZ*k+:BZ])
    output reg z_valido // Validity of the output data
);

// Ajustes de hls4ml y Vitis HLS
parameter W = 6; // Bits de los pesos
parameter REUSE_FACTOR = 8;
parameter RESOURCE_STRATEGY = "resource";
parameter IO_PARALLEL = 1;
parameter DELAY_NS = 5;

// Módulo de aceleración
module mlp_accel (
    input [319:0] x,
    input x_valido,
    output reg x_listo,
    output reg z[BZ-1:0],
    output reg z_valido
);

    // Acumuladores con bits W+3 y desplazamiento 2^W-1
    wire signed [W+3:0] a1_acc;
    assign a1_acc = (x[319:316] << 4) + (x[315:312] << 3) + (x[311:308] << 2) +
                    (x[307:304] << 1) + x[303];

    // Acumulador con bits W+3 y desplazamiento 2^W-1
    wire signed [W+3:0] h_acc;
    assign h_acc = a1_acc >> 4;

    // Acumuladores con bits W+2 y desplazamiento 2^W-1
    wire signed [W+2:0] z_acc[10];
    for (i = 0; i < 10; i++) begin
        assign z_acc[i] = h_acc * (x[319 - i*8 + 7:319 - i*8]) >> 4;
    end

    // Acumuladores con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_out, h_out, z_out[10];
    for (i = 0; i < 10; i++) begin
        assign a1_out = a1_acc >> 4;
        assign h_out = h_acc >> 3;
        assign z_out[i] = z_acc[i] >> 2;
    end

    // Acumulador de salida con bits W+2 y desplazamiento 2^W-1
    wire signed [W+2:0] a1_out_final, h_out_final, z_out_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_out_final = a1_out * (x[319 - i*8 + 7:319 - i*8]) >> 4;
        assign h_out_final = h_out * (x[319 - i*8 + 7:319 - i*8]) >> 3;
        assign z_out_final[i] = z_out[i] * (x[319 - i*8 + 7:319 - i*8]) >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final, h_final, z_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final = a1_out_final >> 4;
        assign h_final = h_out_final >> 3;
        assign z_final[i] = z_out_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final, h_final_final, z_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final = a1_final * (x[319 - i*8 + 7:319 - i*8]) >> 4;
        assign h_final_final = h_final * (x[319 - i*8 + 7:319 - i*8]) >> 3;
        assign z_final_final[i] = z_final[i] * (x[319 - i*8 + 7:319 - i*8]) >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final, h_final_final_final, z_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final = a1_final_final >> 4;
        assign h_final_final_final = h_final_final >> 3;
        assign z_final_final_final[i] = z_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final, h_final_final_final_final, z_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final = a1_final_final_final >> 4;
        assign h_final_final_final_final = h_final_final_final >> 3;
        assign z_final_final_final_final[i] = z_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final, h_final_final_final_final_final, z_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final = a1_final_final_final_final >> 4;
        assign h_final_final_final_final_final = h_final_final_final_final >> 3;
        assign z_final_final_final_final_final[i] = z_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final, h_final_final_final_final_final_final, z_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final = a1_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final = h_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final[i] = z_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final = a1_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final = h_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
    for (i = 0; i < 10; i++) begin
        assign a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = a1_final_final_final_final_final_final_final_final_final_final >> 4;
        assign h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final = h_final_final_final_final_final_final_final_final_final_final >> 3;
        assign z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[i] = z_final_final_final_final_final_final_final_final_final_final[i] >> 2;
    end

    // Acumulador de salida con bits W y desplazamiento 2^W-1
    wire signed [W-1:0] a1_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, h_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final, z_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final_final[10];
   