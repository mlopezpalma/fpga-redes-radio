module pasatodo #(parameter W = 16, AW = 12)(
    input clk,
    input rst,
    input signed [W-1:0] x,
    input [AW-1:0] d,
    input signed [W-1:0] g,
    output reg signed [W-1:0] val_sal,
    output reg signed [W-1:0] y
);

reg [AW-1:0] wp;
reg signed [W-1:0] mem [(1 << AW) - 1 : 0];

always @(posedge clk) begin
    if (rst) begin
        wp <= 0;
        for (int i = 0; i < (1 << AW); i++) begin
            mem[i] <= 0;
        end
    end else begin
        if ((wp + 1) % (1 << AW) == d) begin
            // Actualiza memoria y calcula v
            val_sal <= sat(mem[(wp - d) % (1 << AW)] * g + x, W);
            mem[wp] <= sat(x + mem[wp], W);
        end
    end
end

// Redondeo al más cercano
function [W-1:0] rnd(input signed [W-1:0] p);
  begin
    return (p + {{(W{1'b0}} << (W-2)}) >> (W-1));
  end
endfunction

// Saturación a W bits
function [W-1:0] sat(input signed [W-1:0] v);
  begin
    if (v < -{{(W{1'b0})}}) return -{{(W{1'b0})}};
    else if (v > {{(W{1'b0})}}) return {{(W{1'b0})}};
    else return v;
  end
endfunction

// Calcula y
always @(posedge clk) begin
    if ((wp + d - 1) % (1 << AW) == wp) begin
        // Actualiza y
        y <= sat(mem[(wp - d) % (1 << AW)] * g - mem[wp], W);
    end
end

// Muestra cada 3 ciclos como máximo
always @(posedge clk) begin
    if (!rst && ((wp + 1) % ((3 << AW))) == 0) begin
        // Actualiza memoria y calcula v
        val_sal <= sat(mem[(wp - d) % (1 << AW)] * g + x, W);
        mem[wp] <= sat(x + mem[wp], W);
    end
end

// Calcula y en cada ciclo
always @(posedge clk) begin
    if (!rst) begin
        // Actualiza y
        y <= sat(mem[(wp - d) % (1 << AW)] * g - mem[wp], W);
    end
end

endmodule
