module fft_etapa #(
    parameter N = 64,
    parameter W = 28'd1,
    parameter ESCALA = 0,
    parameter INVERSA = 0
) (
    input wire [N-1:0] ur,
    input wire [N-1:0] ui,
    output reg [N-1:0] real,
    output reg [N-1:0] imaginaria
);
    localparam K = N/2;
    reg [N-1:0] wr, wi, k1, k2, k3;

    always @(*) begin
        wr = W;
        wi = {N{1'b0}};
        for (integer i = 0; i < K; i = i + 1) begin
            if (!INVERSA) begin
                wr = wr << 1;
                wi = wi << 1;
                wi[N-1] = wr[N-1];
            end else begin
                wr = {wr[0], wr[N-2:0]};
                wi = {wi[0], wi[N-2:0]};
            end
        end
    end

    always @(*) begin
        k1 = wr * (ur + ui);
        k2 = ur * (wi - wr);
        k3 = ui * (wr + wi);
        real = k1 - k3;
        imaginaria = k1 + k2;
    end
endmodule

module fft_retardo #(
    parameter N = 64,
    parameter W = 28'd1,
    parameter ESCALA = 0,
    parameter INVERSA = 0
) (
    input wire [N-1:0] real_in,
    input wire [N-1:0] imaginaria_in,
    output reg [N-1:0] real_out,
    output reg [N-1:0] imaginaria_out
);
    reg [N-1:0] tmp_real, tmp_imaginaria;

    always @(*) begin
        if (INVERSA) begin
            tmp_real = -real_in;
            tmp_imaginaria = -imaginaria_in;
        end else begin
            tmp_real = real_in;
            tmp_imaginaria = imaginaria_in;
        end
    end

    assign real_out = tmp_real[N-1:0];
    assign imaginaria_out = tmp_imaginaria[N-1:0];
endmodule

module fft #(
    parameter N = 64,
    parameter W = 28'd1,
    parameter ESCALA = 0,
    parameter INVERSA = 0
) (
    input wire [N-1:0] data_in,
    output reg [N-1:0] data_out
);
    reg [N-1:0] real, imaginaria;
    fft_retardo #(.N(N), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) retardo (
        .real_in(real),
        .imaginaria_in(imaginaria),
        .real_out(data_out[N-1:0]),
        .imaginaria_out(data_out[N:2*N-1])
    );
    fft_etapa #(.N(N), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) etapa (
        .ur(real),
        .ui(imaginaria),
        .real(real),
        .imaginaria(imaginaria)
    );
endmodule

module fft64 #(
    parameter W = 28'd1,
    parameter ESCALA = 0,
    parameter INVERSA = 0
) (
    input wire [63:0] data_in,
    output reg [63:0] data_out
);
    reg [63:0] real, imaginaria;
    fft #(.N(64), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) fft_inst (
        .data_in(data_in),
        .data_out({real, imaginaria})
    );
endmodule
