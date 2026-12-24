module biquad #(parameter W=16, parameter C=18) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] x,
    output reg y,
    output reg desb,
    input wire modo,
    input wire sat,
    input wire re,
    input wire [W_C-1:0] b0, b1, b2, a1, a2
);
    localparam W_C = W + C + 3;
    reg [W_C-1:0] acc, e, s, tmp;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            desb <= 0;
            acc <= 0;
            e <= 0;
        end else begin
            if (val_ent) begin
                case (modo)
                    0: tmp = b0 * x + b1 * x + b2 * x - a1 * y - a2 * y; // Note that x1 and x2 are the same as x in this context
                    default: tmp = acc - s * 2**(C-2);
                endcase

                if (re) begin
                    e <= 2 * tmp - e;
                end else begin
                    case (sat)
                        0: e <= tmp;
                        1: e <= {W_C{tmp[W_C-1]}};
                    endcase
                end

                acc <= acc + e;

                if (acc >= 2**W_C-1 || acc < -2**W_C) begin
                    desb <= 1;
                    y <= {C{1'b0}};
                end else begin
                    desb <= 0;
                    case (modo)
                        0: y <= tmp[C+2:W];
                        default: y <= acc[W+C-1:C];
                    endcase
                end
            end
        end
    end

endmodule

module tb_biquad;
    reg clk, rst, val_ent, modo, sat, re;
    wire y, desb;

    biquad #(.W(16), .C(18)) uut (
        .clk(clk),
        .rst(rst),
        .val_ent(val_ent),
        .x(32'd12000),
        .y(y),
        .desb(desb),
        .modo(0),
        .sat(1),
        .re(0),
        .b0(32'd1), // Example values for b0, b1, b2, a1, a2
        .b1(32'd1),
        .b2(32'd1),
        .a1(32'd1),
        .a2(32'd1)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        val_ent = 0;
        #20;
        rst = 0;
        val_ent = 1;
        #3;
        val_ent = 0;
        #100;
        $finish;
    end

endmodule
