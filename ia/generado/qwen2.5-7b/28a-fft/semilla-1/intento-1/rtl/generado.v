module fft #(
    parameter N=256,
    parameter W=16,
    parameter ESCALA=-1,
    parameter INVERSA=0
) (
    input wire [W-1:0] ent_val,
    input wire clk, rst,
    input wire [W-1:0][N-1:0] in_real,
    input wire [W-1:0][N-1:0] in_imag,
    output reg [W-1:0][N-1:0] out_real,
    output reg [W-1:0][N-1:0] out_imag
);

    parameter S = $clog2(N);
    localparam T = 18;
    localparam M = N >> 1;

    typedef struct packed {
        logic signed [T-1:0] re, im;
    } giro_t;

    giro_t w[M-1:0];

    initial begin
        $readmemh("w256.hex", w);
    end

    reg [W-1:0][N-1:0] in_real_q, in_imag_q;
    reg [W-1:0][N-1:0] out_real_q, out_imag_q;
    reg [W-1:0][N-1:0] w_real[M-1:0], w_imag[M-1:0];
    wire [T-1:0] k = $unsigned({in_real_q[0][S+2:1], in_real_q[0][S+2]});
    wire [W-1:0][N-1:0] real, imag;
    wire [W-1:0][N-1:0] out_real_next, out_imag_next;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            in_real_q <= '{default: 0};
            in_imag_q <= '{default: 0};
            out_real_q <= '{default: 0};
            out_imag_q <= '{default: 0};
        end else if (ent_val) begin
            in_real_q <= in_real;
            in_imag_q <= in_imag;
        end
    end

    always_comb begin
        real = in_real_q + in_imag_q * w[k].re - in_imag_q * w[k].im;
        imag = in_real_q - in_imag_q * w[k].re - in_imag_q * w[k].im;
        if (ESCALE < 0 || (ESCALE >> S) & 1)
            real, imag = {mitad(real), mitad(imag)};
        out_real_next = sat(real, W);
        out_imag_next = sat(imag, W);
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            out_real_q <= '{default: 0};
            out_imag_q <= '{default: 0};
        end else if (!INVERSA) begin
            out_real_q[N-1:0] <= out_real_next;
            out_imag_q[N-1:0] <= out_imag_next;
        end else begin
            out_real_q[N-1:0] <= out_imag_next;
            out_imag_q[N-1:0] <= out_real_next;
        end
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            out_real <= '{default: 0};
            out_imag <= '{default: 0};
        end else if (!INVERSA) begin
            out_real[N-1:0] <= out_real_q;
            out_imag[N-1:0] <= out_imag_q;
        end else begin
            out_real[N-1:0] <= out_imag_q;
            out_imag[N-1:0] <= out_real_q;
        end
    end

    function [W-1:0][N-1:0] sat;
        input logic signed [W-1:0] v;
        begin
            if (v < -1 << (W-1))
                v = -1 << (W-1);
            else if (v > ((1 << (W-1)) - 1))
                v = (1 << (W-1)) - 1;
            sat = v;
        end
    endfunction

    function [W-1:0] mitad;
        input logic signed [W-1:0] v;
        begin
            if ((v >> 1) & 1)
                mitad = (v >> 1) + 1;
            else
                mitad = v >> 1;
        end
    endfunction

endmodule
