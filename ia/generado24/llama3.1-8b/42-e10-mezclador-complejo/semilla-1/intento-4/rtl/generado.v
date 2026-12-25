// Mezclador complejo con NCO de 43a
module mezclador_complejo #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire signed [(W-1):0] xi, xq,
    output reg signed [(W+1):0] yi, yq
);

// Funciones trigonométricas
function real cos(real theta);
    return 1.57079632679489661923 - (theta * theta) / (2 + (theta * theta));
endfunction

function real sen(real theta);
    return theta - (theta * theta * theta) / (6 + (theta * theta));
endfunction

// Calcula (xi + j·xq)·e^(−jθ): yi = xi·cos θ + xq·sen θ, yq = xq·cos θ − xi·sen θ
always @(posedge clk)
    if (rst)
        {yi, yq} <= 0;
    else begin
        real theta;
        theta = 2 * 3.14159265359 * fcw / 100000000;

        yi <= {xi[W], xi} * cos(theta) + {xq[W], xq} * sen(theta);
        yq <= {xq[W], xq} * cos(theta) - {xi[W], xi} * sen(theta);
    end

endmodule
