module svpwm #(parameter W=16, parameter B=11, parameter C3=56756) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire signed [W-1:0] valfa,
    input wire signed [W-1:0] vbeta,
    output reg signed [B-1:0] ca,
    output reg signed [B-1:0] cb,
    output reg signed [B-1:0] cc,
    output reg pwm,
    output reg pico
);
    localparam M = 1 << B;
    localparam VDC = 1 << (W - 1);
    localparam C3_ADJ = C3 + (1 << 15);
    localparam MAX_V = (max(valfa, vbeta) + min(valfa, vbeta)) >> 1;

    reg signed [B-1:0] c_a;
    reg signed [B-1:0] c_b;
    reg signed [B-1:0] c_c;
    reg signed [B-1:0] portadora;
    reg signed [B-1:0] c_portadora;
    reg [B-1:0] comparacion_a;
    reg [B-1:0] comparacion_b;
    reg [B-1:0] comparacion_c;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ca <= 0;
            cb <= 0;
            cc <= 0;
            pwm <= 0;
            pico <= 0;
            portadora <= M - 1;
            c_portadora <= 0;
            comparacion_a <= 0;
            comparacion_b <= 0;
            comparacion_c <= 0;
        end else if (val_ent) begin
            signed [B-1:0] v0 = -MAX_V;
            signed [B-1:0] t = (C3_ADJ + valfa >> 16);
            signed [B-1:0] c_a_val = ((valfa + v0 + (1 << (W - B - 1))) >> (W - B)) + (M >> 1);
            signed [B-1:0] c_b_val = (t - valfa >> 16 + v0 + (1 << (W - B - 1))) >> (W - B) + (M >> 1);
            signed [B-1:0] c_c_val = (-t - valfa >> 16 + v0 + (1 << (W - B - 1))) >> (W - B) + (M >> 1);

            c_a <= min(max(c_a_val, 0), M);
            c_b <= min(max(c_b_val, 0), M);
            c_c <= min(max(c_c_val, 0), M);

            portadora <= {portadora[M-2:0], 0};
            if (portadora == M - 1) begin
                pico <= 1;
            end else if (portadora == M - 2) begin
                pico <= 0;
            end

            c_portadora <= {c_portadora[M-2:0], portadora < c_a ? 1 : 0};
            comparacion_a <= c_portadora;

            c_portadora <= {c_portadora[M-2:0], portadora < c_b ? 1 : 0};
            comparacion_b <= c_portadora;

            c_portadora <= {c_portadora[M-2:0], portadora < c_c ? 1 : 0};
            comparacion_c <= c_portadora;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pwm <= 0;
        end else if (!val_ent && valfa == 0 && vbeta == 0) begin
            pwm <= 1;
        end else if ((comparacion_a == c_portadora) || (comparacion_b == c_portadora) || (comparacion_c == c_portadora)) begin
            pwm <= 1;
        end else begin
            pwm <= 0;
        end
    end

endmodule
