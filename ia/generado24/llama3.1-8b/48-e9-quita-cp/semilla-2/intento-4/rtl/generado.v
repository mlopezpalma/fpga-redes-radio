module quita_cp (
    input clk,
    input rst,
    input signed [15:0] ent_val,
    input signed [15:0] ent_re,
    input signed [15:0] ent_im,

    output reg signed [15:0] sal_val,
    output reg [5:0] sal_k,
    output reg signed [15:0] sal_re,
    output reg signed [15:0] sal_im
);

// Constantes
parameter N = 64;
parameter CP = 16;

reg [N-1:0] re_temp, im_temp; // Temporales para FFT

always @(posedge clk) begin
    if (rst) begin
        // Reset a cero las salidas
        sal_val <= 0;
        sal_k <= 0;
        sal_re <= 0;
        sal_im <= 0;

        re_temp <= {N{1'b0}};
        im_temp <= {N{1'b0}};
    end else begin
        // Contador de muestras válidas por símbolo
        if (ent_val != 16'd0) begin
            // Descarta las muestras del prefijo cíclico
            if (CP > $signed(ent_val)) begin
                re_temp <= {re_temp[N-1], ent_re};
                im_temp <= {im_temp[N-1], ent_im};

                sal_k <= sal_k + 6'd1;
                sal_val <= sal_val + ent_val;

                // Calcula la salida del FFT de 64 puntos dividida por 64
                assign re_out = fft64.re_out[N-1] / N;
                assign im_out = fft64.im_out[N-1] / N;

            end
        end
    end
end

// Conectar los pines de salida del modelo fft64 directamente a las salidas del módulo quita_cp
wire signed [15:0] re_out, im_out;

// FFT de 64 puntos (modelo de 28a)
fft64 fft64 (
    .clk(clk),
    .rst(rst),
    .ent_val(re_temp[N-1]),
    .ent_re(im_temp[N-1]),
    .ent_im(ent_im) // No se usa la parte imaginaria
);

// Asignar las salidas del módulo quita_cp a las variables de salida
assign sal_re = re_out;
assign sal_im = im_out;

endmodule

// Modelo FFT de 64 puntos (modelo de 28a)
module fft64 (
    input clk,
    input rst,
    input signed [15:0] ent_val,
    input signed [15:0] ent_re,
    input signed [15:0] ent_im,

    output reg signed [31:0] re_out, // Cambiar el tamaño del puerto a 32 bits
    output reg signed [31:0] im_out   // Cambiar el tamaño del puerto a 32 bits
);

// Implementación del modelo FFT de 64 puntos (modelo de 28a)
// (Dejar vacío, ya que no se proporciona la implementación del modelo fft64)

endmodule
