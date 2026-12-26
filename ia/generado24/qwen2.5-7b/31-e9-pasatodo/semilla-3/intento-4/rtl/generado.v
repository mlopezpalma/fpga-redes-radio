module pasatodo #(
    parameter W = 16,
    parameter AW = 12
) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [AW-1:0] d,
    input wire [W-1:0] g,
    output reg val_sal,
    output reg [W-1:0] y
);
    localparam W2 = W - 1;
    reg [W-1:0] mem [0:(1<<AW)-1];
    reg [W-1:0] wp, q, v;

    always @(posedge clk) begin
        if (rst) begin
            wp <= 0;
            val_sal <= 0;
            y <= 0;
        end else if (val_ent) begin
            q <= mem[wp - d];
            v <= sat(x + ((q * g) >> W2), W);
            mem[wp] <= v;
            wp <= wp + 1;
            wp <= wp % (1 << AW);
            val_sal <= 1;
            y <= sat(q - ((v * g) >> W2), W);
        end else begin
            val_sal <= 0;
        end
    end

    function [W-1:0] rnd(input [W-1:0] p);
        return (p + (1 << W2)) >> W2;
    endfunction

    function [W-1:0] sat(input [W-1:0] v);
        if (v < -1) begin
            return {W{v[W-1]}};
        end else if (v > $signed({W{1'b0}} - 1)) begin
            return {W{1'b0}};
        end else begin
            return v;
        end
    endfunction
endmodule
