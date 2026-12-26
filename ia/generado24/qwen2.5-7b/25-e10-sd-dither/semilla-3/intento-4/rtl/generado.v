module sd_dither #(parameter W=16, parameter G=5, parameter DB=17)(
    input wire clk,
    input wire rst,
    input wire [W-1:0] x,
    output reg y
);
    localparam bi = W + G;
    reg [bi-1:0] w1;
    reg [DB-1:0] d;
    reg [32-1:0] lfsr;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            w1 <= 0;
            y <= 0;
            lfsr <= 32'h80200003;
        end else begin
            d = lfsr[DB-1:0] - (1 << (DB - 1));
            if ((w1 + d) >= 0)
                y <= 1;
            else
                y <= 0;
            w1 <= envuelve(w1 + x - (2*(y ? 1 : -1)*((1 << W) - 1)), bi);
            lfsr <= (lfsr >> 1) ^ ((lfsr[0] ? 32'h80200003 : 0));
        end
    end

    function [bi-1:0] envuelve;
        input [bi-1:0] v;
        localparam m = 1 << bi;
        begin
            envuelle = ((v + (m >> 1)) % m) - (m >> 1);
        end
    endfunction
endmodule
