module svpwm(
    input  [W-1:0] valfa, vbeta,
    output [B-1:0] ca, cb, cc,
    output         pwm, pico,
    input  clk, rst
);

parameter W = 16;
parameter B = 11;
parameter C3 = 'h56756;

reg signed [W-1:0] val_ent, val_sal;
reg signed [B-1:0] portadora;

wire c, pico_signal;

always @(posedge clk) begin
    if (rst) begin
        val_ent <= 0;
        portadora <= 'h8000;
    end else begin
        val_ent <= ~val_ent;
        if (val_ent == 1'b1) begin
            // Clarke inversa con √3/2 en Q0.16
            real t = C3 * vbeta + (1 << 15);
            real h = valfa >> 1;
            real v[] = {(valfa, t - h, -t - h)};
            real v0 = -(max(v) + min(v)) >> 1; // secuencia cero
            reg signed [B-1:0] out[];
            for (int i = 0; i < 3; i++) begin
                real vx = v[i];
                reg signed [B-1:0] c = ((vx + v0 + (1 << (W - B - 1))) >> (W - B - 1)) + (1 << (B - 1));
                out[i] = min(max(c, 0), 1 << B);
            end
            ca <= out[0];
            cb <= out[1];
            cc <= out[2];
        end
    end
end

always @(posedge clk) begin
    if (val_ent == 1'b1 && val_sal != 1'b1) begin
        portadora <= portadora + 1;
    end else if (val_ent != 1'b1 && val_sal == 1'b1) begin
        portadora <= portadora - 1;
    end
end

always @(posedge clk) begin
    c <= portadora < ca;
end

reg signed [B-1:0] pwm_a, pwm_b, pwm_c;

always @(posedge clk) begin
    if (val_ent == 1'b1 && val_sal != 1'b1) begin
        pwm_a <= portadora < ca;
        pwm_b <= portadora < cb;
        pwm_c <= portadora < cc;
    end else if (val_ent != 1'b1 && val_sal == 1'b1) begin
        pwm_a <= ~pwm_a;
        pwm_b <= ~pwm_b;
        pwm_c <= ~pwm_c;
    end
end

reg signed [B-1:0] pwm;

always @(posedge clk) begin
    if (val_ent == 1'b1 && val_sal != 1'b1) begin
        // portadora triangular de B bits 0…2^B−1, 2^B−1…0 (periodo 2·2^B)
        pwm <= c;
    end else if (val_ent != 1'b1 && val_sal == 1'b1) begin
        // registrada: la muestra k es la comparación de la portadora en k − 1
        pwm <= c;
    end
end

always @(posedge clk) begin
    pico_signal <= (portadora == ca);
end

reg signed [B-1:0] c;

always @(posedge clk) begin
    if (val_ent == 1'b1 && val_sal != 1'b1) begin
        // portadora triangular de B bits 0…2^B−1, 2^B−1…0 (periodo 2·2^B)
        c <= portadora < ca;
    end else if (val_ent != 1'b1 && val_sal == 1'b1) begin
        // registrada: la muestra k es la comparación de la portadora en k − 1
        c <= pwm_a;
    end
end

reg signed [B-1:0] pico;

always @(posedge clk) begin
    if (rst) begin
        pico <= 0;
    end else begin
        pico <= pico_signal & ~pwm_a & ~pwm_b & ~pwm_c;
    end
end

endmodule
