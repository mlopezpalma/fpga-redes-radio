module cordic #(parameter W=16, parameter ITER=16, parameter G=4) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x_ent,
    input wire [W-1:0] y_ent,
    input wire [W-1:0] z_ent,
    output reg val_sal,
    output reg signed [W+2*G-1:0] x_sal,
    output reg signed [W+2*G-1:0] y_sal,
    output reg signed [W+2*G-1:0] z_sal
);

localparam M = 1 << (W - 1);
localparam G_BITS = $clog2(G + 1);
localparam ITER_MAX = ITER;
localparam W_Z = W + G;

reg [31:0] atan_table[0:ITER-1];
initial begin
    for (int i = 0; i < ITER; i = i + 1) begin
        atan_table[i] = round(atan2(1, 2 ** (i + 1)) * (2 ** 32));
    end
end

reg [W_Z-1:0] x, y, z;
reg signed [W+G-1:0] x_reg, y_reg, z_reg;
reg [ITER_MAX:0] iter_count;
reg [G_BITS-1:0] g_shift;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_sal <= 0;
        x_sal <= 0;
        y_sal <= 0;
        z_sal <= 0;
        x_reg <= 0;
        y_reg <= 0;
        z_reg <= 0;
        iter_count <= 0;
    end else if (val_ent) begin
        x_reg <= x_ent << G;
        y_reg <= y_ent << G;
        z_reg <= z_ent << G - 1;
        g_shift <= 0;

        case ({z_reg[W-1:W-G], z_reg[W+G-1:W]})
            2'b0_0: begin
                x_sal <= x_reg + (y_reg >> iter_count);
                y_sal <= y_reg - (x_reg >> iter_count);
                z_sal <= z_reg - atan_table[iter_count];
            end
            2'b1_0: begin
                x_sal <= x_reg - (y_reg >> iter_count);
                y_sal <= y_reg + (x_reg >> iter_count);
                z_sal <= z_reg + atan_table[iter_count];
            end
        endcase

        if (iter_count < ITER) begin
            g_shift <= g_shift + 1;
            x_reg <= x_reg - (y_reg >> iter_count);
            y_reg <= y_reg + (x_reg >> iter_count);
            z_reg <= z_reg - atan_table[iter_count];
            iter_count <= iter_count + 1;
        end else begin
            val_sal <= 1;
            x_sal <= x_reg >>> G;
            y_sal <= y_reg >>> G;
            z_sal <= z_reg >>> (G - 1);
        end
    end
end

function signed [W+2*G-1:0] round(signed [W+2*G-1:0] val);
    if (val[W+2*G-1]) begin
        return {val[W+2*G-1], val[W+2*G-2:0]} + 1;
    end else begin
        return val;
    end
endfunction

function real atan2(real y, real x);
    if (x == 0) begin
        if (y > 0) return pi / 2;
        else if (y < 0) return -pi / 2;
        else return 0; // Avoid division by zero
    end else begin
        return atan(y/x);
    end
endfunction

endmodule
