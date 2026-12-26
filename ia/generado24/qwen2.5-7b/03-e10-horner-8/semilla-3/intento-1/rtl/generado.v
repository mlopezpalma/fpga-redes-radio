module horner8 #(parameter W=16, parameter F=15, parameter ETAPAS=8) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [W-1:0] c0, c1, c2, c3, c4,
    output reg val_sal,
    output reg signed [W+F-1:0] y
);

reg signed [W+F-1:0] p[ETAPAS+1];
reg signed [W-1:0] c[5];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_sal <= 0;
        for (integer i = 0; i < ETAPAS + 1; i = i + 1) begin
            p[i] <= 0;
            c[i] <= 0;
        end
    end else if (val_ent) begin
        c[4] <= c4;
        c[3] <= c3;
        c[2] <= c2;
        c[1] <= c1;
        c[0] <= c0;
        p[ETAPAS] <= 0;
    end else if (val_ent && ETAPAS > 0) begin
        for (integer i = ETAPAS; i > 0; i = i - 1) begin
            p[i-1] <= p[i] + (p[i][W+F-1:W] << F) + c[i];
        end
    end else if (ETAPAS == 0 && val_ent) begin
        y <= p[0][W:F];
        val_sal <= 1;
    end
end

endmodule
