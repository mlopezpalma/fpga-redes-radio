module cordic_vector #(parameter W=16, parameter ITER=16, parameter G=4)(
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire signed [W-1:0] x_ent,
    input wire signed [W-1:0] y_ent,
    output reg val_sal,
    output reg signed [W+2-1:0] x_sal,
    output reg [W-1:0] z_sal
);
    localparam ZW = W + G;
    localparam Z_MAX = (1 << ZW) - 1;

    wire signed [W-1:0] x_reg, y_reg;
    reg signed [ZW-1:0] x_acc, y_acc;
    reg [ZW-1:0] z_acc;
    reg sign_y;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            x_sal <= 0;
            z_sal <= 0;
            x_reg <= 0;
            y_reg <= 0;
            x_acc <= 0;
            y_acc <= 0;
            z_acc <= 0;
            sign_y <= 1'b0;
        end else if (val_ent) begin
            x_reg <= x_ent;
            y_reg <= y_ent;
            sign_y <= (x_ent < 0) ? 1'b1 : 1'b0;
            val_sal <= 1;
        end else begin
            val_sal <= 0;
        end
    end

    generate
        genvar i;
        for (i = 0; i < ITER; i = i + 1) begin : iter_gen
            assign sign_y = y_reg[ZW-2:ZW-3] != 2'b00 ? 1'b1 : 1'b0;

            always_ff @(posedge clk or posedge rst) begin
                if (rst) begin
                    x_acc <= 0;
                    y_acc <= 0;
                    z_acc <= 0;
                end else if (val_ent) begin
                    // Pre-rotation π if x < 0
                    x_acc <= sign_y ? -x_reg : x_reg;
                    y_acc <= sign_y ? -y_reg : y_reg;
                    z_acc <= sign_y ? {1'b1, z_reg} : z_reg;
                end else begin
                    reg signed [ZW-1:0] x_temp, y_temp;
                    reg [ZW-1:0] z_temp;

                    if (sign_y) begin
                        x_temp = x_acc - (y_acc >> i);
                        y_temp = y_acc + (x_acc >> i);
                        z_temp = z_acc - atan32(i);
                    end else begin
                        x_temp = x_acc + (y_acc >> i);
                        y_temp = y_acc - (x_acc >> i);
                        z_temp = z_acc + atan32(i);
                    end

                    x_acc <= x_temp;
                    y_acc <= y_temp;
                    z_acc <= z_temp;
                end
            end

            assign x_sal = (x_acc >> G) + (1 << (W-1));
            assign z_sal = (z_acc & Z_MAX) - (1 << (W-1));
        end
    endgenerate

endmodule
