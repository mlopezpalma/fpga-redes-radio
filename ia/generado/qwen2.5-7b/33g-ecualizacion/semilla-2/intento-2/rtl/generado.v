module ecualizacion #(
    parameter ANCHO = 160,
    parameter ALTO = 120,
    parameter S = 24
) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [7:0] pix_e,
    output reg listo_e,
    input wire modo,
    input wire tabla_we,
    input wire [7:0] tabla_dir,
    input wire [7:0] tabla_dato,
    output reg val_s,
    output reg sof_s,
    output reg [7:0] pix_s,
    output reg fin
);
    localparam N = ANCHO * ALTO;
    
    reg [255:0][7:0] histograma;
    reg [9:0] ciclo;
    integer k, i;
    parameter K = (255 << S) + N / 2;
    parameter N_real = N;
    reg [8:0] C[256];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            listo_e <= 1'b0;
            val_s <= 1'b0;
            sof_s <= 1'b0;
            pix_s <= 8'h00;
            fin <= 1'b0;
            histograma <= 256'd0;
            for (k = 0; k < 256; k = k + 1) begin
                histograma[k] <= k;
            end
            C[0] <= 0;
            for (i = 1; i < 256; i = i + 1) begin
                C[i] <= 0;
            end
        end else if (modo == 0 && ciclo >= N_real + 260) begin
            fin <= 1'b1;
            listo_e <= 1'b1;
        end else if (ciclo >= N_real) begin
            for (k = 0; k < 256; k = k + 1) begin
                histograma[k] <= 0;
            end
            fin <= 1'b0;
            listo_e <= 1'b0;
        end else if (ciclo == N_real - 1) begin
            fin <= 1'b0;
            listo_e <= 1'b0;
        end else if (val_e && sof_e) begin
            pix_s <= T[pix_e];
            histograma[pix_e] <= histograma[pix_e] + 1;
            val_s <= 1'b1;
            sof_s <= 1'b1;
            ciclo <= ciclo + 2'd2;
        end else if (ciclo < N_real) begin
            pix_s <= T[pix_e];
            histograma[pix_e] <= histograma[pix_e] + 1;
            val_s <= 1'b1;
            sof_s <= 1'b1;
            ciclo <= ciclo + 2'd2;
        end else if (ciclo < N_real + 260) begin
            fin <= 1'b0;
            listo_e <= 1'b0;
        end else begin
            val_s <= 1'b0;
            sof_s <= 1'b0;
            pix_s <= 8'h00;
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (k = 0; k < 256; k = k + 1) begin
                C[k] <= 0;
            end
        end else if (ciclo >= N_real - 1 && modo == 0) begin
            for (k = 0; k < 256; k = k + 1) begin
                C[k] <= histograma[k];
            end
            for (k = 1; k < 256; k = k + 1) begin
                C[k] <= C[k - 1] + histograma[k];
            end
        end else if (tabla_we && ciclo >= N_real) begin
            T[tabla_dir] <= min(255, ((C[tabla_dir] * K + (1 << (S - 1))) >> S));
        end
    end
    
    function [7:0] min(input integer a, input integer b);
        if (a < b) begin
            return a;
        end else begin
            return b;
        end
    endfunction

    reg [255:0][7:0] T;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (k = 0; k < 256; k = k + 1) begin
                T[k] <= k;
            end
        end else if (ciclo >= N_real && modo == 0) begin
            for (k = 0; k < 256; k = k + 1) begin
                T[k] <= min(255, ((C[k] * K + (1 << (S - 1))) >> S));
            end
        end
    end

endmodule
