module biquad_df2t #(parameter W = 16, parameter C = 18) (
    input clk,
    input rst,
    input val_ent,
    input [W-1:0] x,
    input [C-1:0] b0, b1, b2, a1, a2,
    input modo, sat,
    output reg [C-1:0] val_sal,
    output reg [W-1:0] y,
    output reg desb
);

reg s1_s, s1_ns;
reg [C-1:0] s2_s, s2_ns;

wire signo = (a1[C-2] | a2[C-2]);

assign desb = (modo == 1) ? ((s1_s & ~y[W-1]) | (s2_s[C-2] & ~y[W-1])) : 
                ((sat == 1) ? (|s1_s) | (|s2_s[C-2:0]) : (~&s1_s) | (~&s2_s[C-2:0]));

assign val_sal = {signo, s1_ns} + b0 * x;

always @(posedge clk)
    if (rst) begin
        s1_s <= 0;
        s2_s <= 0;
    end else if (val_ent) begin
        s1_s <= b1 * x - a1 * y + s2_s[C-1];
        s2_s <= b2 * x - a2 * y;
    end

always @(posedge clk)
    if (rst) begin
        s1_ns <= 0;
        s2_ns <= 0;
    end else if (val_ent) begin
        s1_ns <= b1 * x - a1 * {signo, y[W-1:0]} + s2_s[C-1];
        s2_ns <= b2 * x - a2 * {signo, y[W-1:0]};
    end

always @(posedge clk)
    if (rst) begin
        val_sal <= 0;
    end else if (val_ent) begin
        val_sal <= val_sal + b0 * x;
        s1_ns <= s1_ns;
    end

always @(posedge clk)
    if (rst) begin
        y <= 0;
    end else if (val_ent) begin
        y <= s1_ns;
    end

endmodule
