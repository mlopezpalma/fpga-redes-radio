module lvds_iq (
    input wire clk,
    input wire rst,
    input wire modo2r,
    input wire [6:0] d_r,
    input wire [6:0] d_f,
    input wire fr_r,
    input wire fr_f,
    output reg i0,
    output reg q0,
    output reg i1,
    output reg q1,
    output reg val,
    output reg err,
    output reg eng
);
    reg [6:0] r_r, r_f, r_frr, r_frf;
    reg [7:0] a, b;
    reg fa, fb, fb_ant, pv;
    reg [3:0] pos;
    reg eng_reg, buena;
    reg im, qm;
    reg [11:0] ti0, tq0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            r_r <= 7'b0;
            r_f <= 7'b0;
            r_frr <= 7'b0;
            r_frf <= 7'b0;
            a <= 8'b0;
            b <= 8'b0;
            fa <= 1'b0;
            fb <= 1'b0;
            fb_ant <= 1'b0;
            pv <= 1'b0;
            pos <= 4'd0;
            eng_reg <= 1'b0;
            buena <= 1'b1;
            im <= 1'b0;
            qm <= 1'b0;
            ti0 <= 12'b0;
            tq0 <= 12'b0;
            i0 <= 12'b0;
            q0 <= 12'b0;
            i1 <= 12'b0;
            q1 <= 12'b0;
            val <= 1'b0;
            err <= 1'b0;
        end else begin
            r_r <= d_r;
            r_f <= d_f;
            r_frr <= fr_r ? r_f : r_frf;
            r_frf <= fr_f ? r_frr : r_frf;

            if (pv) begin
                if ((fa && !fb_ant) || (!fa && fb_ant)) pos <= 4'd0;
                else if (pos < 3)
                    pos <= pos + 1;
            end

            if (pos == 3) begin
                im <= a[6:0];
                qm <= b[6:0];

                if (modo2r) begin
                    ti0 <= i0;
                    tq0 <= q0;
                    i0 <= {i0[10:6], im[5:0]};
                    q0 <= {q0[10:6], qm[5:0]};
                    i1 <= 0;
                    q1 <= 0;
                end else begin
                    i0 <= {i0[10:6], im[5:0]};
                    q0 <= {q0[10:6], qm[5:0]};
                    i1 <= 0;
                    q1 <= 0;
                end

                if (eng_reg && pos != 3) buena <= 0;

                eng_reg <= 1;
            end else if (pos == 2) begin
                if (!fb_ant)
                    fa <= 1'b1;
                else
                    fb <= 1'b1;
                pv <= 1'b1;
            end else if (pos == 1) begin
                if (fa && !fb_ant) begin
                    fb_ant <= fb;
                    fb <= 0;
                    fa <= 1;
                end else if (!fa && fb_ant) begin
                    fb_ant <= fb;
                    fb <= 1;
                    fa <= 0;
                end

                a <= r_f;
                b <= r_r;

                if (fr_f)
                    pv <= 0;
            end else if (pos == 0) begin
                eng_reg <= 0;
                buena <= 1'b1;
                fb_ant <= fb;
                fa <= 0;
                fb <= 0;
                pv <= 0;
            end

            if ((fa && !fb_ant) || (!fa && fb_ant)) pos <= 4'd0;

            i1 <= im[6:0];
            q1 <= qm[6:0];

            val <= eng_reg & buena;
        end
    end
endmodule
