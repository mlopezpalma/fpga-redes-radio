module aleatorizador8 (
    input wire clk, rst,
    input wire carga, autosinc, deshacer,
    input wire [6:0] semilla,
    output reg x_val,
    output reg [7:0] y
);

parameter LATENCIA = 1;

reg [7:0] r;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        r <= 7'b7F;
        x_val <= 1'b0;
        y <= 8'b0;
    end else if (carga) begin
        r <= semilla;
        x_val <= 1'b0;
        y <= 8'b0;
    end else begin
        reg [7:0] t, entra;
        {t, entra} = paso(r, autosinc, deshacer);
        r <= entra;
        y <= t;
        x_val <= (carga) ? 1'b0 : y_val;
    end
end

function [7:0] paso (
    input reg [7:0] r,
    input wire autosinc,
    input wire deshacer
);
    reg [7:0] t, entra;
    t = (r >> 3) ^ (r >> 6);
    if (autosinc) begin
        entra = (deshacer ? r : t);
    end else begin
        entra = ((t << 1) & 8'b111_1111);
    end
    return entra;
endfunction

endmodule
