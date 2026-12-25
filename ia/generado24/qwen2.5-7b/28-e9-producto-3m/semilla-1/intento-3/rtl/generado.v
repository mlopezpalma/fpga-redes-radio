module fft64 #(
    parameter N       = 64,
    parameter W       = 10,
    parameter ESCALA  = 12,
    parameter INVERSA = 0
) (
    input wire [W-1:0] clk,
    input wire         rst,
    input wire         start,
    output reg         ready,
    input wire [N*W-1:0][W-1:0] in_real,
    input wire [N*W-1:0][W-1:0] in_imag,
    output reg [N*W-1:0][W-1:0] out_real,
    output reg [N*W-1:0][W-1:0] out_imag
);
    localparam K = N/2;
    reg [W-1:0] wr, wi, ur, ui;
    reg [2*W-1:0] k1, k2, k3;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            ready <= 0;
        end else if (start && ~ready) begin
            ready <= 1;
            wr <= cos(2*pi/N);
            wi <= -sin(2*pi/N);
            ur <= in_real[0];
            ui <= in_imag[0];
        end else if (ready) begin
            k1 <= {wr * (ur + ui), W{1'b0}};
            k2 <= {ur * (wi - wr), W{1'b0}};
            k3 <= {ui * (wr + wi), W{1'b0}};

            out_real[0] <= k1[W-1:0] - k3[W-1:0];
            out_imag[0] <= k1[W-1:0] + k2[W-1:0];

            for (integer i = 1; i < K; i = i + 1) begin
                fft_etapa #(
                    .N(N),
                    .W(W),
                    .ESCALA(ESCALA),
                    .INVERSA(INVERSA)
                ) fft_etapa_i (
                    .clk(clk),
                    .rst(rst),
                    .start(start),
                    .ready(ready),
                    .in_real(in_real[i]),
                    .in_imag(in_imag[i]),
                    .out_real(out_real[i]),
                    .out_imag(out_imag[i])
                );
            end
        end else if (ready && i == K-1) begin
            ready <= 0;
        end
    end

endmodule

module fft_etapa #(
    parameter N       = 28,
    parameter W       = 10,
    parameter ESCALA  = 12,
    parameter INVERSA = 0
) (
    input wire [W-1:0] clk,
    input wire         rst,
    input wire         start,
    output reg         ready,
    input wire [N*W-1:0][W-1:0] in_real,
    input wire [N*W-1:0][W-1:0] in_imag,
    output reg [N*W-1:0][W-1:0] out_real,
    output reg [N*W-1:0][W-1:0] out_imag
);
    localparam K = N/2;
    reg [W-1:0] wr, wi, ur, ui;
    reg [2*W-1:0] k1, k2, k3;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            ready <= 0;
        end else if (start && ~ready) begin
            ready <= 1;
            wr <= cos(2*pi/N);
            wi <= -sin(2*pi/N);
            ur <= in_real[0];
            ui <= in_imag[0];
        end else if (ready) begin
            k1 <= {wr * (ur + ui), W{1'b0}};
            k2 <= {ur * (wi - wr), W{1'b0}};
            k3 <= {ui * (wr + wi), W{1'b0}};

            out_real[0] <= k1[W-1:0] - k3[W-1:0];
            out_imag[0] <= k1[W-1:0] + k2[W-1:0];

            for (integer i = 1; i < K; i = i + 1) begin
                fft_etapa #(
                    .N(N),
                    .W(W),
                    .ESCALA(ESCALA),
                    .INVERSA(INVERSA)
                ) fft_etapa_i (
                    .clk(clk),
                    .rst(rst),
                    .start(start),
                    .ready(ready),
                    .in_real(in_real[i]),
                    .in_imag(in_imag[i]),
                    .out_real(out_real[i]),
                    .out_imag(out_imag[i])
                );
            end
        end else if (ready && i == K-1) begin
            ready <= 0;
        end
    end

endmodule

module fft_retardo #(
    parameter N       = 28,
    parameter W       = 10,
    parameter ESCALA  = 12,
    parameter INVERSA = 0
) (
    input wire [W-1:0] clk,
    input wire         rst,
    input wire         start,
    output reg         ready,
    input wire [N*W-1:0][W-1:0] in_real,
    input wire [N*W-1:0][W-1:0] in_imag,
    output reg [N*W-1:0][W-1:0] out_real,
    output reg [N*W-1:0][W-1:0] out_imag
);
    localparam K = N/2;
    reg [W-1:0] ur, ui;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            ready <= 0;
        end else if (start && ~ready) begin
            ready <= 1;
            ur <= in_real[0];
            ui <= in_imag[0];
        end else if (ready) begin
            out_real <= {N{ur}};
            out_imag <= {N{ui}};
        end
    end

endmodule
