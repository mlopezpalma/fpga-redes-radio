module lvds_iq(
    input clk,
    input rst,
    input [1:0] modo2r,
    input [5:0] d_r,
    input [5:0] d_f,
    input fr_r,
    input fr_f,
    output reg signed [11:0] i0,
    output reg signed [11:0] q0,
    output reg signed [11:0] i1,
    output reg signed [11:0] q1,
    output reg val,
    output err,
    output eng
);

reg signed [11:0] ti0, tq0;
reg signed [11:0] ti1, tq1;
reg [6:0] im, qm;
reg fase;
reg pv;

reg [5:0] a, b;
reg fa, fb_ant, fb;

reg [2:0] pos, enga;
reg buena;

always @(posedge clk) begin
    if (rst) begin
        fase <= 0;
        pv <= 1'b0;
        a <= 'b0;
        b <= 'b0;
        fa <= 'b0;
        fb <= 'b0;
        fb_ant <= 'b0;
        pos <= 'b0;
        enga <= 'b0;
        buena <= 'b0;
        im <= 'b0;
        qm <= 'b0;
        ti0 <= 'b0;
        tq0 <= 'b0;
    end
    else begin
        d_r_d_f <= {d_r, d_f};
        fr_r_fr_f <= {fr_r, fr_f};

        if (fase == 1) begin
            a <= d_r_d_f[5:0];
            b <= d_f[5:0];
            fa <= fb;
            fb_ant <= fb;
        end

        else begin
            pv <= 1'b1;
            a <= d_r_d_f[5:0];
            b <= d_f[5:0];
            fb <= fr_r_fr_f[3];
            fb_ant <= fr_r_fr_f[2];
        end

        if (fb && !fa) begin
            fase <= ~fase;
        end

        case (pos)
            3'd0:
                begin
                    pv <= 1'b0;
                    im <= a;
                    qm <= b;
                    ti0 <= s12({im, a});
                    tq0 <= s12({qm, b});

                    if (fa && fb) begin
                        enga <= ~enga;
                        buena <= fa & fb;
                    end

                    else begin
                        enga <= 1'b0;
                        buena <= 1'b0;
                    end

                    case (pos)
                        3'd0:
                            begin
                                i0 <= ti0[11:6];
                                q0 <= tq0[11:6];
                            end
                        3'd1:
                            begin
                                i1 <= ti0[5:0];
                                q1 <= tq0[5:0];
                            end
                        default:
                            begin
                                i0 <= 'b0;
                                q0 <= 'b0;
                                i1 <= 'b0;
                                q1 <= 'b0;
                            end
                    endcase

                    if (enga) begin
                        val <= enga & buena;
                        err <= ~enga | !buena;
                    end

                    else begin
                        val <= 1'b0;
                        err <= 1'b0;
                    end
                end
            default:
                begin
                    pv <= 1'b0;
                    im <= 'b0;
                    qm <= 'b0;
                    ti0 <= 'b0;
                    tq0 <= 'b0;

                    case (pos)
                        3'd2:
                            begin
                                i0 <= ti0[11:6];
                                q0 <= tq0[11:6];
                            end
                        default:
                            begin
                                i0 <= 'b0;
                                q0 <= 'b0;
                            end
                    endcase

                    val <= 1'b0;
                    err <= 1'b0;
                end
        endcase

        pos <= (pos + 1) % 4;

    end
end

wire [11:0] w_i0, w_q0, w_i1, w_q1;
assign {w_i0[11:6], w_i0[5:0]} = ti0;
assign {w_q0[11:6], w_q0[5:0]} = tq0;
assign {w_i1[11:6], w_i1[5:0]} = ti1;
assign {w_q1[11:6], w_q1[5:0]} = tq1;

endmodule
