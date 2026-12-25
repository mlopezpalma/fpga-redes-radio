module lora_rx_sf8(
    input clk,
    input rst,
    input ent_val,
    input signed [15:0] ent_re,
    input signed [15:0] ent_im,
    output reg sim_val,
    output reg [7:0] sim,
    output reg [32:0] pico
);

// Importación de módulos necesarios
import "DPI-C" function void chirp_table_gen(int M);
import "DPI-C" function void fft_gyro_256();

reg signed [15:0] buffer_re [255:0];
reg signed [15:0] buffer_im [255:0];
reg [7:0] sim_reg;
reg [32:0] pico_reg;

// Generación de la tabla del chirp
initial begin
    chirp_table_gen(256);
end

// Función para realizar la FFT de 256 puntos
always @(posedge clk or posedge rst) begin
    if (rst) begin
        sim_val <= 0;
        sim_reg <= 8'b0;
        pico_reg <= 33'b0;
    end else begin
        // Actualización del buffer con los datos de entrada
        for (int i = 0; i < 256; i = i + 1) begin
            if (ent_val && i == 0) begin
                buffer_re[i] <= ent_re;
                buffer_im[i] <= ent_im;
            end
        end

        // Realizar la FFT de los datos en el buffer
        fft_gyro_256(buffer_re, buffer_im);

        // Determinar el pico y simbolización
        reg [31:0] max_index = 0;
        reg signed [31:0] max_val = 0;

        for (int i = 0; i < 256; i = i + 1) begin
            if ({buffer_re[i], buffer_im[i]} > {max_val, 0}) begin
                max_index = i;
                max_val = {buffer_re[i], buffer_im[i]};
            end
        end

        sim_reg <= max_index[7:0];
        pico_reg <= (max_val * max_val)[32:0];

        // Determinar si hay un nuevo símbolo
        if (sim_reg != sim) begin
            sim_val <= 1;
            sim <= sim_reg;
        end else begin
            sim_val <= 0;
        end
    end
end

// Asignación de los valores de salida
assign sim = sim_reg;
assign pico = pico_reg;

endmodule
