module pasatodo #(
    parameter W = 16,
    parameter AW = 12
)(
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
    reg signed [W-1:0] qmem [(1<<AW)-1:0];
    reg signed [W-1:0] v, q;
    integer wp;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wp <= 0;
            for (integer i = 0; i < (1<<AW); i = i + 1) begin
                qmem[i] <= 0;
            end
            val_sal <= 0;
        end else if (val_ent) begin
            q <= qmem[wp - d];
            v = $signed({x, 1'b0}) + $unsigned((q * g) >> W2);
            v = {W{v[W-1]}} + ({v >> W2} & ~{(W2{1'b0})});
            qmem[wp] <= v;
            wp <= wp + 1;
            if (wp == (1<<AW)) wp <= 0;
            val_sal <= 1;
        end else begin
            v = qmem[wp - d];
            q = $signed(qmem[wp - d]) - $unsigned((v * g) >> W2);
            q = {W{q[W-1]}} + ({q >> W2} & ~{(W2{1'b0})});
            wp <= wp + 1;
            if (wp == (1<<AW)) wp <= 0;
            val_sal <= 0;
        end
    end

    always @(*) begin
        y = q;
    end
endmodule
