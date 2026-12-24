module producto_q (
    input wire clk,
    input wire rst,
    input signed [W-1:0] a,
    input signed [W-1:0] b,
    output reg signed [W-1:0] y
);

parameter W = 16;   // bits de a, b e y (con signo)
parameter F = 15;   // bits fraccionarios

localparam L = W - F - 1;          // índice del bit de signo

reg [2*L+1:0] p;                    // producto exacto

initial begin
    $readmemh("producto_q.hex", p);
end

function signed [W-1:0] resize (
    input signed [2*L+1:0] x,
    input integer L,
    input integer F,
    input string mode = "fixed_saturate",
    input string round = "fixed_round"
);

case (mode)
    "fixed_saturate": begin
        if ((x[L + F] > 8'h7f) || (x[L + F] < -8'h80))
            x[L + F:0] = {W{1'b0}};
        else
            x[L + F:0] = x;
    end
    "fixed_round": begin
        if ((x[L + F] > 8'h7f) || (x[L + F] < -8'h80))
            x[L + F:0] = {W{1'b0}};
        else
            x[L + F:0] = x;
    end
endcase

case (round)
    "fixed_round": begin
        if ((x[L + F] > 8'h7f) || (x[L + F] < -8'h80))
            p[L + F:0] = {W{1'b0}};
        else
            p[L + F:0] = x;
    end
endcase

resize = p;

endfunction

always @(posedge clk)
begin
    if (rst == 1'b1)
    begin
        p <= {2*L+1{1'b0}};
        y <= {W{1'b0}};
    end
    else
    begin
        // etapa 1: producto exacto (un DSP)
        p <= a * b;
        // etapa 2: vuelta al formato de salida
        integer new_L = W - F - 1;          // índice del bit de signo
        integer new_F = F;                  // bits fraccionarios
        y <= resize(p, new_L, new_F);
    end
end

endmodule
