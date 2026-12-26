module pasatodo #(parameter W=16, AW=12) (
    input  wire clk,
    input  wire rst,
    input  wire [W-1:0] x,
    input  wire signed [W-1:0] g,
    input  wire [AW-1:0] d,
    output reg signed [W-1:0] val_ent,
    output reg signed [W-1:0] y,
    output reg val_sal
);

reg signed [W-1:0] v;
reg signed [W-1:0] q;

always @(posedge clk) begin
    if (rst) begin
        v <= 0;
        q <= 0;
    end else begin
        if ((d >= 1) && ((d % 3) == 0)) begin
            q <= x + (v * g);
            val_ent <= sat(q, W);
            v <= sat(v - (q * g), W);
        end
    end
end

reg [AW-1:0] wp;
reg [W-1:0] mem [(1 << AW)-1:0];

always @(posedge clk) begin
    if (rst) begin
        wp <= 0;
        for (integer i = 0; i < (1 << AW); i++) begin
            mem[i] <= 0;
        end
    end else begin
        if ((d >= 1) && ((d % 3) == 0)) begin
            mem[wp] <= val_ent;
            wp <= (wp + 1);
        end
    end
end

assign y = sat(mem[(wp - d) % (1 << AW)] * g, W);

always @(posedge clk) begin
    if ((d >= 1) && ((d % 3) == 0)) val_sal <= 1'b1;
end

endmodule
