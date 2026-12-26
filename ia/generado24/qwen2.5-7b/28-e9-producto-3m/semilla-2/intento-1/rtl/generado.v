module fft_etapa #(
    parameter N = 64,
    parameter W = 28'd1,
    parameter ESCALA = 32'd1,
    parameter INVERSA = 0
) (
    input wire [N-1:0] ur, ui,
    output reg [N-1:0] real, imag
);
    localparam K = N/4;
    wire [K-1:0] wr, wi;

    genvar i;
    generate
        for (i = 0; i < K; i = i + 1) begin
            assign wr[i] = W >> (2*i);
            assign wi[i] = {N{1'b0}};
            if (!INVERSA)
                wi[i] = -wr[i];
            else
                wi[i] = wr[i];
        end
    endgenerate

    reg [2*N-1:0] k1, k2, k3;
    assign k1 = (ur + ui) * wr;
    assign k2 = ur * (wi - wr);
    assign k3 = ui * (wr + wi);

    always @(ur, ui, wr, wi) begin
        real <= {N{1'b0}} + (k1 - k3)[N-1:0];
        imag <= {N{1'b0}} + (k1 + k2)[N-1:0];
    end
endmodule

module fft_retardo #(
    parameter N = 64,
    parameter W = 28'd1,
    parameter ESCALA = 32'd1,
    parameter INVERSA = 0
) (
    input wire [N-1:0] in_real, in_imag,
    output reg [N-1:0] out_real, out_imag
);
    reg [N-1:0] buffer_real, buffer_imag;
    assign out_real = buffer_real;
    assign out_imag = buffer_imag;

    always @(posedge W) begin
        buffer_real <= in_real;
        buffer_imag <= in_imag;
    end
endmodule

module fft #(
    parameter N = 64,
    parameter W = 28'd1,
    parameter ESCALA = 32'd1,
    parameter INVERSA = 0
) (
    input wire [N-1:0] in_real, in_imag,
    output reg [N-1:0] out_real, out_imag
);
    localparam L = $clog2(N/4);
    reg [L-1:0] etapas;
    genvar i;
    generate
        for (i = 0; i < L; i = i + 1) begin : etapas_gen
            assign etapas[i] = 0;
        end
    endgenerate

    always @(posedge W) begin
        if (etapas == {L{1'b0}}) begin
            fft_retardo #(.N(N), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) u_retardo (
                .in_real(in_real),
                .in_imag(in_imag),
                .out_real(out_real),
                .out_imag(out_imag)
            );
        end
    end
endmodule

module fft64 #(
    parameter W = 28'd1,
    parameter ESCALA = 32'd1,
    parameter INVERSA = 0
) (
    input wire [63:0] in_real, in_imag,
    output reg [63:0] out_real, out_imag
);
    fft #(.N(64), .W(W), .ESCALA(ESCALA), .INVERSA(INVERSA)) u_fft (
        .in_real(in_real),
        .in_imag(in_imag),
        .out_real(out_real),
        .out_imag(out_imag)
    );
endmodule
