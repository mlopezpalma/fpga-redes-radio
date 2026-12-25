module quita_cp(
    input clk,
    input rst,
    input signed [15:0] ent_val,  // entrada válida
    input signed [15:0] ent_re,   // entrada real
    input signed [15:0] ent_im,   // entrada imaginaria
    output reg signed [15:0] sal_val,  // salida válida (sin prefijo cíclico)
    output reg signed [5:0] sal_k[6], // salida késimo binario (orden natural)
    output reg signed [15:0] sal_re,   // salida real
    output reg signed [15:0] sal_im   // salida imaginaria
);

parameter N = 64;  // número de muestras en el símbolo OFDM
parameter CP = 16;  // longitud del prefijo cíclico

reg [N-1:0] re, im;  // entradas reales e imaginarias (sin prefijo cíclico)
reg [15:0] val;      // salida válida (sin prefijo cíclico)

always @(posedge clk) begin
    if (rst) begin
        sal_val <= 16'd0;
        for (int i = 0; i < N; i++) begin
            re[i] <= 16'd0;
            im[i] <= 16'd0;
        end
    end else begin
        // descarta las muestras del prefijo cíclico y pasa las restantes a fft64
        for (int i = CP-1; i < N; i++) begin
            re[i-CP+1] <= ent_re[i];
            im[i-CP+1] <= ent_im[i];
        end

        // procesa el símbolo OFDM completo
        val <= 16'd0;
        for (int i = CP-1; i < N; i++) begin
            val <= {val[15:2], ent_val[i]};
        end

        sal_val <= val;

        // calcula los valores de salida para cada binario késimo
        for (int i = 0; i < N/8; i++) begin
            // Usamos una función condicional para asegurarnos de que solo se permitan valores enteros en la salida.
            sal_k[i] <= {1'b0, re[CP+i*8+7] >= 0 ? 1 : 0, im[CP+i*8+7] >= 0 ? 1 : 0};
            // Usamos una función condicional para asegurarnos de que solo se permitan valores enteros en la salida.
            sal_re <= {sal_re[15:2], re[CP+i*8+7] >= 0 ? re[CP+i*8+7] : -re[CP+i*8+7]};
            // Usamos una función condicional para asegurarnos de que solo se permitan valores enteros en la salida.
            sal_im <= {sal_im[15:2], im[CP+i*8+7] >= 0 ? im[CP+i*8+7] : -im[CP+i*8+7]};
        end
    end
end

endmodule
