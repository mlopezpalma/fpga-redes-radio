module svpwm #(parameter W=16, parameter B=11, parameter C3=56756) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire signed [W-1:0] valfa,
    input wire signed [W-1:0] vbeta,
    output reg c0,
    output reg c1,
    output reg c2,
    output reg pwm
);

    localparam M = 1 << B;
    localparam VDC = 1 << (W - 1);
    localparam C3_RED = C3 >> 16;

    wire signed [W-1:0] v0;
    assign v0 = {VDC, -((max({valfa, C3_RED * vbeta + (1 << 15), -(C3_RED * vbeta + (1 << 15))}) + min({valfa, C3_RED * vbeta + (1 << 15), -(C3_RED * vbeta + (1 << 15))})) >> 1)} >> 1;

    reg [W-1:0] ca, cb, cc;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c0 <= 0;
            c1 <= 0;
            c2 <= 0;
            pwm <= 0;
            ca <= VDC >> B;
            cb <= VDC >> B;
            cc <= VDC >> B;
        end else if (val_ent) begin
            {ca, cb, cc} <= $signed({(valfa + v0), (C3_RED * vbeta - valfa >> 1 + v0), -(C3_RED * vbeta - valfa >> 1 + v0)});
            c0 <= ca[B-1] + ($unsigned(ca) >> B)[B-1:B];
            c1 <= cb[B-1] + ($unsigned(cb) >> B)[B-1:B];
            c2 <= cc[B-1] + ($unsigned(cc) >> B)[B-1:B];
            pwm <= 0;
            for (integer i = 0; i < M; i = i + 1) begin
                if (i < ca || i > cb || i > cc) pwm <= ~pwm;
            end
        end else begin
            c0 <= c0;
            c1 <= c1;
            c2 <= c2;
            pwm <= pwm;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            {pwm, ca, cb, cc} <= 4'b0000;
        end else if (val_ent) begin
            {pwm, ca, cb, cc} <= 4'b0100;
            #6 {pwm, ca, cb, cc} <= 4'b1000;
        end else begin
            {pwm, ca, cb, cc} <= {pwm, ca, cb, cc};
        end
    end

endmodule
