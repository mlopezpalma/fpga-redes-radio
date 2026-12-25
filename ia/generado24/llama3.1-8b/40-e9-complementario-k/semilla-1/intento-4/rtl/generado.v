// Módulo de filtro complementario con constante de tiempo en una entrada
module complementario_k(
    input clk,
    input rst,
    input [3:0] k,
    input signed [15:0] w,
    input signed [15:0] b0,
    input signed [31:0] z,
    output reg signed [31:0] val_sal,
    output reg signed [31:0] theta
);

reg signed [31:0] th;
reg signed [31:0] e;

always @ (posedge clk) begin
    if (rst) begin
        th <= 0;
    end else begin
        // Complementario
        e <= ((z << 16) - (th + ((w - b0) << 16)));
        th <= (th + ((e + (1 << (k - 1))) >> k)) >> 16;
        val_sal <= th;
    end
end

// Redondeo
always @ (posedge clk) begin
    if (rst) begin
        theta <= 0;
    end else begin
        case(k)
            4'd1: theta <= ajusta(th + ((w - b0) << 16));
            default: theta <= ajusta(th >> 16);
        endcase
    end
end

// Función de ajuste (redondeo)
function [31:0] ajusta;
input signed [31:0] v;
begin
    if (v[31]) begin
        ajusta = v - (1 << 48);
    end else begin
        ajusta = v;
    end
end
endfunction

endmodule
