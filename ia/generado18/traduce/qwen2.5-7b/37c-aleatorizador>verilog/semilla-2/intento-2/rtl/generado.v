// Aleatorizador x^7 + x^4 + 1 en Verilog-2005: misma entidad y mismo ciclo a ciclo que aleatorizador.v.
module aleatorizador (
    input wire clk,
    input wire rst,
    input wire carga,
    input wire [6:0] semilla,
    input wire autosinc,
    input wire deshacer,
    input wire x_val,
    input wire x,
    output reg y,
    output reg y_val
);

    reg [6:0] r;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            r <= 7'b1;
            y_val <= 0;
        end else if (carga) begin
            r <= semilla;
        end else if (x_val && !carga) begin
            r[6] <= x ^ r[3];
            r[5:0] <= r[5:0];
            y_val <= 1;
            y <= r[6];
        end else if (!autosinc && deshacer) begin
            y_val <= 1;
            r[6:0] <= {r[5:0], x};
        end else if (!autosinc && !deshacer) begin
            y_val <= 1;
            r[6] <= x ^ r[3];
            r[5:0] <= r[5:0];
            y <= r[6];
        end else if (autosinc) begin
            y_val <= 1;
            r[6] <= x ^ r[3];
            r[5:0] <= r[5:0];
            y <= r[6];
        end
    end

endmodule
