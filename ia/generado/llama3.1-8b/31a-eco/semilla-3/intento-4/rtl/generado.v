module eco #(parameter W = 16, parameter AW = 12)
(
    input logic clk,
    input logic rst,
    input logic val_ent,
    input logic [W-1:0] x,
    input logic [AW-1:0] d,
    input logic signed [W-2:0] g,
    output logic val_sal,
    output logic signed [W-1:0] y
);

reg [AW-1:0] wp;
reg signed [W-1:0] mem [(1 << AW) - 1:0];

function logic signed [W-1:0] sat(val);
    if (val > (signed ((1 << (W-1)) - 1)))
        val = (signed ((1 << (W-1)) - 1));
    else if (val < -(signed (1 << (W-1))))
        val = -(signed (1 << (W-1)));
    return val;
endfunction

always @(posedge clk)
begin
    if (rst)
        begin
            wp <= 0;
            val_sal <= 0;
        end
    else
        begin
            if (val_ent)
                begin
                    y <= sat(x + round(g * mem [(wp - d) % ((1 << AW))] / (1 << (W-2))));
                    mem [wp] <= y;
                    wp <= (wp + 1) % (1 << AW);
                end
            else if (wp > 0)
                begin
                    val_sal <= 1;
                end
        end
end

always @(posedge clk)
begin
    if (rst)
        begin
            mem [(1 << AW) - 1:0] <= {AW{1'b0}};
        end
end

endmodule
