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

    // Lee los factores de giro desde el archivo hex
    initial begin
        $readmemh("w256.hex", w);
    end

    reg [W-1:0][N-1:0] in_real_q, in_imag_q;
    reg [W-1:0][N-1:0] out_real_q, out_imag_q;
    giro_t w[M-1:0];

    // Carga los factores de giro en la memoria
    initial begin
        $readmemh("w256.hex", w);
    end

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
        for (int i = 0; i < N; i++) begin
            int k = $unsigned({in_real_q[i][S+2:1], in_real_q[i][S+2]});
            logic signed [W-1:0] real_i, imag_i;
            real_i = in_real_q[i] + in_imag_q[i] * w[k].re - in_imag_q[i] * w[k].im;
            imag_i = in_real_q[i] - in_imag_q[i] * w[k].re - in_imag_q[i] * w[k].im;

            if (ESCALE < 0 || (ESCALE >> S) & 1)
                real_i, imag_i = {mitad(real_i), mitah(imag_i)};
            out_real_q[i] = sat(real_i, W);
            out_imag_q[i] = sat(imag_i, W);
        end
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            out_real_q <= '{default: 0};
            out_imag_q <= '{default: 0};
        end else if (!INVERSA) begin
            out_real_q <= out_real_next;
            out_imag_q <= out_imag_next;
        end else begin
            out_real_q <= out_imag_next;
            out_imag_q <= out_real_next;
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

    function [W-1:0] sat;
        input logic signed [W-1:0] v;
        if (v < -1 << (W-1))
            return -1 << (W-1);
        else if (v > ((1 << (W-1)) - 1))
            return (1 << (W-1)) - 1;
        else
            return v;
    endfunction

    function [W-1:0] mitad;
        input logic signed [W-1:0] v;
        if ((v >> 1) & 1)
            return (v >> 1) + 1;
        else
            return v >> 1;
    endfunction

endmodule
