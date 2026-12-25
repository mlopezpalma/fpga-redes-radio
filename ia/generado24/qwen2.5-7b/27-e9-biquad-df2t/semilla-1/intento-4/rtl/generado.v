module biquad_df2t #(
    parameter W = 16,
    parameter C = 18
) (
    input wire clk, rst,
    input wire val_ent,
    input wire [W-1:0] x,
    input wire [C-1:0] b0, b1, b2, a1, a2,
    input wire mode, sat,
    output reg desb,
    output reg val_sal,
    output reg [W-1:0] y
);
    localparam S1_WIDTH = C + W - 1;
    localparam S2_WIDTH = C + W - 1;

    reg [S1_WIDTH-1:0] s1, s2;
    wire [C+1:0] prod1, prod2, prod3, prod4, prod5;
    reg [W-1:0] acc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            desb <= 0;
            s1 <= 0;
            s2 <= 0;
            acc <= 0;
        end else if (val_ent) begin
            prod1 = b1 * x;
            prod2 = a1 * y;
            prod3 = b2 * x;
            prod4 = a2 * y;

            s1 <= prod1 - prod2 + s2;
            s2 <= prod3 - prod4;

            acc <= b0 * x + s1;
        end
    end

    always @(posedge clk) begin
        if (val_ent && !desb) begin
            case(mode)
                0: y <= {acc[W-1], acc[W-2:C], 2'b00} + ({acc[W-1], acc[W-2:C], 2'b00} >> C); // Redondeo al más cercano
                1: y <= {acc[W-1:C], 2'b00}; // Truncamiento hacia cero
            endcase
            val_sal <= 1;
            desb <= sat ? (y[W-1] == 1'b1) : (y[W-1] == 1'b0);
        end else begin
            val_sal <= 0;
            desb <= 0;
        end
    end

endmodule
