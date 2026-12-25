module divisor #(parameter WX=24, parameter WN=15)(
    input wire clk, rst,
    input wire inicio,
    input wire [WX-1:0] x,
    input wire [WN-1:0] n,
    output reg listo,
    output reg [WX-1:0] q
);
    localparam WQ = WX + 1;
    reg [WQ-1:0] s;
    reg [WN-1:0] n_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s <= 0;
            q <= 0;
            listo <= 0;
        end else if (inicio) begin
            s <= x;
            n_reg <= n;
            q <= 0;
            listo <= 0;
        end else if (~listo & ~n_reg[WN-1]) begin
            if (s[n_reg] == 1'b1) begin
                s <= {1'b0, s[WQ-2:1]};
            end else begin
                s <= s - n_reg;
            end
            q <= {q[WX-1:1], 1'b0};
        end else if (n_reg[WN-1]) begin
            listo <= 1;
        end else if (inicio & n == 0) begin
            // Si n es cero, seteamos el cociente a 2^WX - 1 y listo a 1
            q <= {WX{1'b1}};
            listo <= 1;
        end
    end

endmodule
