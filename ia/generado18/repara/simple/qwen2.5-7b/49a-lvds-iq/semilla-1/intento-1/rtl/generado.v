module lvds_iq(
    input clk,
    input rst_n,
    input [5:0] d_r,
    input [5:0] d_f,
    input fr_r,
    input fr_f,
    output reg i0,
    output reg q0,
    output reg i1,
    output reg q1,
    output reg val,
    output reg err,
    output eng
);

    localparam MODE2R_WIDTH = 1;
    localparam LATENCY = 3;

    // Internal registers and signals
    reg [5:0] r, p_f, p_frf;
    reg [5:0] a, b, fa, fb, pv;
    reg [5:0] fb_ant;
    reg pos, eng, buena;
    reg im, qm;
    reg ti0, tq0;

    // Reset signal
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r <= 6'b000000;
            a <= 6'b000000;
            b <= 6'b000000;
            fa <= 0;
            fb <= 0;
            p_f <= 0;
            p_frf <= 0;
            pv <= 0;
            fb_ant <= 0;
            pos <= 0;
            eng <= 0;
            buena <= 0;
            im <= 0;
            qm <= 0;
            ti0 <= 0;
            tq0 <= 0;
            i0 <= 0;
            q0 <= 0;
            i1 <= 0;
            q1 <= 0;
            val <= 0;
            err <= 0;
        end else begin
            r <= d_r;
            p_f <= r[5:0];
            p_frf <= r[3:0];
            a <= b;
            b <= d_f;
            fa <= fb;
            fb <= fr_f;
            pv <= 1;
            fb_ant <= fb;

            if (pv) begin
                pos <= pos + 1;
                eng <= eng | ((pos == 3) & !eng);
                buena <= buena & (fa == (pos % 2));

                if (pos % 2 == 0) begin
                    im <= a[5:4]; // Correctly select the MSB and LSB of 'a'
                    qm <= b[5:4];
                end else begin
                    i0 <= {im, a[3:0]}; // Combine MSB of 'im' with LSB of 'a'
                    q0 <= {qm, b[3:0]};
                    i1 <= {a[3:0], im}; // Combine MSB of 'a' with 'im'
                    q1 <= {b[3:0], qm}; // Combine MSB of 'b' with 'qm'
                    val <= eng & buena;
                end
            end else if (eng) begin
                eng <= 0;
                buena <= 0;
                err <= 1;
            end
        end
    end

endmodule
