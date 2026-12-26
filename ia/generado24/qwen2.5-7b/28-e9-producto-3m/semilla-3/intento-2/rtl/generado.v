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
    always @(*) begin
        if (INVERSA) begin
            real_out = -real_in;
            imaginaria_out = -imaginaria_in;
        end else begin
            real_out = real_in;
            imaginaria_out = imaginaria_in;
        end
    end
endmodule

module fft #(
    parameter N = 64,
    parameter W = 28'd1,
    parameter ESCALA = 0,
    parameter INVERSA = 0
) (
    input wire [N-1:0] data_in_real,
    input wire [N-1:0] data_in_imaginaria,
    output reg [N-1:0] data_out_real,
    output reg [N-1:0] data_out_imaginaria
);
    reg [N-1:0] real, imaginaria;
    fft_retardo #(.N(N), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) retardo (
        .real_in(real),
        .imaginaria_in(imaginaria),
        .real_out(data_out_real),
        .imaginaria_out(data_out_imaginaria)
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
    input wire [63:0] data_in_real,
    input wire [63:0] data_in_imaginaria,
    output reg [63:0] data_out_real,
    output reg [63:0] data_out_imaginaria
);
    reg [63:0] real, imaginaria;
    fft #(.N(64), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) fft_inst (
        .data_in_real(data_in_real),
        .data_in_imaginaria(data_in_imaginaria),
        .data_out_real(real[63:0]),
        .data_out_imaginaria(real[127:64])
    );
endmodule
