// Mezclador complejo con NCO de 43a
module mezclador_complejo #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire signed [(W-1):0] xi, xq,
    output reg signed [(W+1):0] yi, yq
);

// Calcula (xi + j·xq)·e^(−jθ): yi = xi·cos θ + xq·sen θ, yq = xq·cos θ − xi·sen θ
always @(posedge clk)
    if (rst)
        {yi, yq} <= 0;
    else begin
        real cos_theta, sen_theta;
        cos_theta = $cos(2 * 3.14159265359 * fcw / 100000000);
        sen_theta = $sin(2 * 3.14159265359 * fcw / 100000000);

        yi <= {xi[W], xi} * cos_theta + {xq[W], xq} * sen_theta;
        yq <= {xq[W], xq} * cos_theta - {xi[W], xi} * sen_theta;
    end

endmodule
