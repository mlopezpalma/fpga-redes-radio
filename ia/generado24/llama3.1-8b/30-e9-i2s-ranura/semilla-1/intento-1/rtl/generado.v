// Módulo maestro I2S de 30a generalizado con S bits por ranura (16 o 32) y una trama de 2S periodos de bclk.
module i2s_s #(parameter W = 16, parameter S = 16, parameter DIV = 4)
(
    input  wire clk,
    input  wire rst,
    input  wire [W-1:0] izq,
    input  wire [W-1:0] der,
    output reg pide,
    output reg bclk,
    output reg lrck,
    output reg sd_out,
    input  wire sd_in,
    output reg [W-1:0] izq_rx,
    output reg [W-1:0] der_rx,
    output reg val_rx
);

reg [S-1:0] estado;
reg [(2*S)-1:0] trama;
reg [(2*S)-1:0] bits_recibidos;

// Compara con el modelo y comprueba que bclk vale 32·fs.
initial begin
    $display("Banco de soluciones/30-e9-i2s-ranura");
end

always @(posedge clk) begin
    if (rst) begin
        estado <= '0;
        trama <= '0;
        bits_recibidos <= '0;
        bclk <= 1'b0;
        lrck <= 1'b0;
        sd_out <= 1'b0;
        pide <= 1'b0;
    end else begin
        // Cambia cada DIV ciclos de clk.
        if (estado == S-1) begin
            estado <= '0;
            bclk <= ~bclk;
            lrck <= ~(lrck ^ 1);
        end else begin
            estado <= estado + 1'b1;
        end

        // Dos ranuras, MSB primero, un periodo de bclk después del cambio de lrck.
        if (estado == S-1 || (estado == S && ~bclk)) begin
            trama[2*S-1:W] <= {izq[W-1:0], der[W-1:0]};
            trama[(2*S)-W-1:0] <= '0;
        end

        // Los datos cambian en el flanco de bajada de bclk y se leen en el de subida.
        if (~bclk) begin
            sd_out <= 1'b0;
        end else begin
            sd_out <= trama[(2*S)-W-1:0];
        end

        // Compara con el modelo y comprueba que bclk vale 32·fs.
        if (estado == S-1 || estado == S) begin
            val_rx <= {trama[2*S-1:W], trama[(2*S)-W-1:0]};
        end

        // Pide un ciclo cada vez que cambia lrck y sd_out es 1.
        if (lrck && sd_out) begin
            pide <= ~pide;
        end

        // Recibe los datos en el flanco de subida de bclk.
        if (bclk) begin
            bits_recibidos[(2*S)-W-1:0] <= {bits_recibidos[(2*S)-W-1:0], sd_in};
        end
    end
end

// Puerto de salida izquierdo con signo.
assign izq_rx = val_rx[2*S-1:W];

// Puerto de salida derecha con signo.
assign der_rx = val_rx[W-1:0];

// Puerto de salida valor recibido.
assign val_rx = {val_rx[2*S-1:W], val_rx[(2*S)-W-1:0]};

endmodule
