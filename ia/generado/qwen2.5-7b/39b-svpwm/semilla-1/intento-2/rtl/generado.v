module svpwm #(
    parameter W = 16,
    parameter B = 11,
    localparam C3 = 56756
) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [W-1:0] valfa,
    input wire [W-1:0] vbeta,
    output reg [B-1:0] ca,
    output reg [B-1:0] cb,
    output reg [B-1:0] cc,
    output reg pwm,
    output reg pico
);
    localparam VDC = 1 << (W - 1);
    localparam M = 1 << B;
    localparam MASCARA = (1 << W) - 1;

    reg v0;
    reg [B-1:0] c;
    reg [B-1:0] portadora;
    wire [B-1:0] cmpa, cmpb, cmpc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ca <= 0;
            cb <= 0;
            cc <= 0;
            pwm <= 0;
            pico <= 0;
            portadora <= M - 1;
            v0 <= 0;
            c <= 0;
        end else if (val_ent) begin
            v0 <= {W{1'b0}} - ((max({valfa, C3 * vbeta + VDC >> 16}, 0) + min({valfa, C3 * vbeta + VDC >> 16}, 0)) >> W);
            c <= (2 << B - 1) + red((v0 + {W{1'b0}} + VDC) >> W - 1 - B);
            portadora <= {B{1'b0}} - portadora;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cmpa <= M - 1;
            cmpb <= M - 1;
            cmpc <= M - 1;
        end else if (!val_ent && c != 0) begin
            cmpa <= portadora < c ? 0 : M - 1;
            cmpb <= portadora < c ? 0 : M - 1;
            cmpc <= portadora < c ? 0 : M - 1;
        end else if (val_ent && c != 0) begin
            cmpa <= portadora < c ? 0 : M - 1;
            cmpb <= portadora < c ? 0 : M - 1;
            cmpc <= portadora < c ? 0 : M - 1;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ca <= 0;
            cb <= 0;
            cc <= 0;
        end else if (!val_ent && c != 0) begin
            ca <= cmpa;
            cb <= cmpb;
            cc <= cmpc;
        end else if (val_ent && c != 0) begin
            ca <= cmpa;
            cb <= cmpb;
            cc <= cmpc;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pwm <= 0;
            pico <= 0;
        end else if (!val_ent && c != 0) begin
            pwm <= portadora < c ? 1 : 0;
            pico <= 0;
        end else if (val_ent && c != 0) begin
            pwm <= portadora < c ? 1 : 0;
            pico <= 0;
        end else if (!val_ent && c == 0) begin
            pwm <= 0;
            pico <= 0;
        end else if (val_ent && c == 0) begin
            pwm <= 0;
            pico <= portadora >= M / 2 ? 1 : 0;
        end
    end

endmodule

function [W-1:0] max #(
    input wire [W-1:0] a,
    input wire [W-1:0] b
);
    assign max = (a > b) ? a : b;
endfunction

function [W-1:0] min #(
    input wire [W-1:0] a,
    input wire [W-1:0] b
);
    assign min = (a < b) ? a : b;
endfunction

function [B-1:0] red #(
    input wire [W-1:0] x
);
    assign red = x + VDC >> 16;
endfunction
