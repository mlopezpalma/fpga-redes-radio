module aleatorizador8 #(
    parameter MODE_ADDITIVE = 1,
    parameter MODE_AUTOSYNC = 2,
    parameter MODE_UNDO = 4
) (
    input wire clk, rst,
    input wire carga,
    input wire [6:0] semilla,
    input wire autosinc,
    input wire deshacer,
    output reg x_val,
    output reg [7:0] x,
    output reg [7:0] y
);
    localparam POLINOMIO = 37;
    reg [7:0] r;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            r <= 7'h7F;
            x <= 8'b01000011; // Inicializar x con el polinomio x^7 + x^4 + 1
            y <= 8'b0;
            x_val <= 1'b0;
        end else if (carga) begin
            r <= semilla;
            x <= {x[6:0], 1'b0};
            y <= 8'b0;
            x_val <= 1'b0;
        end else begin
            reg [7:0] t, y_temp;
            t = ((r >> 3) ^ (r >> 6)) & 1;
            if (!autosinc && !deshacer) begin // Modo aditivo
                y_temp = x ^ t;
                x_val <= 1'b1;
            end else if (autosinc && !deshacer) begin // Modo autosincronizado
                y_temp = x ^ t;
                x_val <= y_temp[7];
            end else if (!autosinc && deshacer) begin // Modo deshacer
                y_temp = x;
                x_val <= 1'b0;
            end else begin
                y_temp = t;
                x_val <= 1'b0;
            end
            r <= (r << 1) | y_temp[7];
            y <= y_temp;
        end
    end
endmodule
