module media_exp #(parameter W=16, parameter K=4, parameter G=4) (
    input wire clk,
    input wire rst,
    input wire x_val,
    input wire signed [W-1:0] x,
    output reg signed [W-1:0] y,
    output reg y_val
);
    reg signed [W+G-1:0] acc;

    always @(posedge clk) begin
        if (rst) begin
            acc <= 0;
            y_val <= 0;
        end else if (x_val) begin
            // Asegurarse de que el resultado tenga W+G bits con signo.
            acc <= {acc[W+G-1:W], ((x << G) - acc) >> K};
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            y <= 0;
            y_val <= 0;
        end else if (!rst && !y_val) begin
            // No hay salida hasta el segundo flanco después del reset.
            y <= 0;
        end else begin
            // Calcular y asegurarse de que tenga W bits con signo.
            y <= (acc[W+G-1:W] + (1 << (G-1))) >> G;
        end
    end
endmodule
