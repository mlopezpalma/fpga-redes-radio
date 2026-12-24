module eco #(parameter AW = 12, parameter W = 16) (
    input wire clk,
    input wire rst,
    input wire [AW-1:0] d,
    input wire signed [W-1:0] g,
    input wire val_ent,
    output reg signed [W-1:0] y,
    output reg val_sal,
    output reg wp
);

wire [AW-1:0] addr;
reg signed [W-1:0] x, q;

always @(posedge clk)
if (rst) begin
    wp <= 0;
end else if (val_ent) begin
    addr <= d;
    y <= 0;
    val_sal <= 0;
end

always @(posedge clk)
begin
    if (!rst && val_ent) begin
        x <= g * q + {1'b0, W-2{1'bz}};
        y <= $signed({W{1'b0}}(x + (q >> (W - 1))) + {1'b0, W-2{1'bz}});
    end else if (!rst && val_ent) begin
        q <= x;
        wp <= (wp + 1);
    end
end

always @(posedge clk)
if (!rst && wp == addr) begin
    val_sal <= 1;
end

reg signed [W-1:0] mem [0:2**AW-1];

initial begin
    for (int i = 0; i < 2**AW; i++) begin
        mem[i] = 0;
    end
end

always @(posedge clk)
if (!rst) begin
    mem[wp] <= q;
end

assign val_sal = wp == addr;

always @(*)
begin
    if (val_ent)
    begin
        y <= $signed({W{1'b0}}(x + (q >> (W - 1))) + {1'b0, W-2{1'bz}});
    end
end

endmodule
