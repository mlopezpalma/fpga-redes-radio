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

module sat #(parameter W=16) (
    input  wire signed [W-1:0] v,
    output reg signed [W-1:0] out
);
  assign out = (v > (1 << (W - 1))) ? (1 << (W - 1)) - 1 : ((v < -(1 << (W - 1))) ? -(1 << (W - 1)) : v);
endmodule

module rnd #(parameter W=16) (
    input  wire signed [W-1:0] p,
    output reg signed [W-1:0] out
);
  assign out = (p + (1 << (W - 2))) >> (W - 1);
endmodule

reg [AW-1:0] wp;
reg [W-1:0] mem [(1 << AW)-1:0];

sat sat_inst (.v(v), .out(val_ent));
sat sat_inst_2 (.v(q), .out(y));

rnd rnd_inst (.p(mem[(wp - d) % (1 << AW)] * g), .out(y));

always @(posedge clk) begin
    if (rst) begin
        v <= 0;
        q <= 0;
        for (integer i = 0; i < (1 << AW); i++) begin
            mem[i] <= 0;
        end
        wp <= 0;
    end else begin
        if ((d >= 1) && ((d % 3) == 0)) begin
            q <= x + (v * g);
            val_ent <= sat_inst.out;
            v <= sat_inst_2.out;
            mem[wp] <= val_ent;
            wp <= (wp + 1);
        end
    end
end

always @(posedge clk) begin
    if ((d >= 1) && ((d % 3) == 0)) val_sal <= 1'b1;
end

endmodule
