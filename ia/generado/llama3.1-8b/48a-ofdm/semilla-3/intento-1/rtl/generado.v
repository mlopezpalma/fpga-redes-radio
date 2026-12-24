module ofdm_tx #(parameter A = 16384, AP = 23170) (
    input clk,
    input reset_n,
    input [15:0] d[63:0],
    output reg [31:0] y_k[63:0]
);

// Instancia IFFT64
wire [31:0] ifft64_out;
module ifft64 #(parameter N = 64) (
    .clk(clk),
    .reset(reset_n),
    .in(ifft_in),
    .out(ifft_out)
);
assign ifft_in = {d[63], d[62], ..., d[1], d[0]};

// Trama de 80 ciclos
reg [31:0] ent_val;
reg [2:0] k;

always @(posedge clk) begin
    if (k < 64) begin
        // Pilotos y datos QPSK Gray ±A
        case (k)
            7: ifft_in = {AP, 28'd0};
            21: ifft_in = {-AP, 28'd0};
            43: ifft_in = {AP, 28'd0};
            57: ifft_in = {-AP, 28'd0};
            default:
                // Pilotos y datos QPSK Gray ±A
                case (d[k*4+3])
                    A: ifft_in = {A, d[k*4]};
                    -A: ifft_in = {-A, d[k*4]};
                    default: ifft_in = 28'd0;
                endcase
        endcase
    end
    else begin
        ent_val <= 0;
    end

    // Prefijo de 16 con BRAM
    if (k >= 48 && k < 64) begin
        y_k[k] <= d[k-48];
    end
    else if (k >= 0 && k < 16) begin
        y_k[k+48] <= d[63-k];
    end

    k <= k + 1;
end

// Instancia de la BRAM para el prefijo
reg [31:0] bram_out [63:0];

module bram #(parameter N = 64, M = 2) (
    input clk,
    input reset_n,
    input [15:0] din[0:M-1],
    output reg [31:0] dout[0:N-1]
);

reg [31:0] mem [0:N*M-1];

always @(posedge clk) begin
    if (reset_n == 0) begin
        for (int i = 0; i < N*M; i++) begin
            mem[i] <= 32'd0;
        end
    end
    else begin
        for (int i = 0; i < M; i++) begin
            if (din[i][15:8] == 48'h00) begin
                mem[din[i][7:0]] <= din[i][31:16];
            end
        end
    end

    for (int i = 0; i < N; i++) begin
        dout[i] <= mem[i*M + bram_in[15:8]];
    end
end

// Instancia de la BRAM para el prefijo
assign bram_in = {48'h00, k};
assign y_k = bram_out;

endmodule
