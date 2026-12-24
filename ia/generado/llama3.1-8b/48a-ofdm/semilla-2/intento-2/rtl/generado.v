module ofdm_tx #(parameter A = 16384, AP = 23170) (
    input logic clk,
    input logic rst_n,

    // datos de entrada
    input logic [15:0] d [0:A-1],

    // salida
    output logic [7:0] y_k
);

// instanciar IFFT64
fft fft64 (
    .clk(clk),
    .rst_n(rst_n),
    .din({d[63], d[62], d[61], d[60], d[59], d[58], d[57], d[56],
          d[55], d[54], d[53], d[52], d[51], d[50], d[49], d[48]}),
    .waddr({7, 43, 57, 21}),
    .wdata({AP, AP, -AP, -AP}),
    .dout(dout)
);

// instanciar BRAM
reg [15:0] bram_data [0:A-1];
initial begin
    for (int i = 0; i < A; i++) begin
        bram_data[i] = 16'b0000000000000000;
    end
end

always @(posedge clk) begin
    if (rst_n == 0) begin
        // inicializar BRAM con cero
        for (int i = 0; i < A; i++) begin
            bram_data[i] = 16'b0000000000000000;
        end
    end else begin
        case ({tb, p})
            3'd0: begin
                // subportadora k = t entra en la IFFT
                if (t < 64) begin
                    fft64.din[15] <= d[t];
                    fft64.din[14] <= d[t];
                    fft64.din[13] <= d[t];
                    fft64.waddr[0] <= {7, t};
                    fft64.wdata[0] <= A;
                end
            end
            3'd1: begin
                // pilotos reales +AP en 7 y -AP en 21
                if (t == 7) begin
                    fft64.waddr[0] <= {7, t};
                    fft64.wdata[0] <= AP;
                end else if (t == 21) begin
                    fft64.waddr[0] <= {7, t};
                    fft64.wdata[0] <= -AP;
                end
            end
            default: begin
                // datos QPSK Gray ±A leídos de d cuando pide = 1
                if (pide == 1) begin
                    fft64.din[15] <= d[t];
                    fft64.din[14] <= d[t];
                    fft64.waddr[0] <= {7, t};
                    fft64.wdata[0] <= A;
                end
            end
        endcase

        // prefijo de 16 con BRAM
        if (t >= 48 && t <= 63) begin
            bram_data[t-48] <= d[t];
        end else if (t == 0 || t == 64) begin
            bram_data[0] <= 16'b0000000000000000;
        end

        // salida y_k
        if (t < 64) begin
            y_k <= fft64.dout[7];
        end else begin
            y_k <= 8'b00000000;
        end
    end
end

// señal de reloj para la IFFT
reg [2:0] tb, p, t;

always @(posedge clk) begin
    if (rst_n == 0) begin
        tb <= 3'd0;
        p <= 3'd0;
        t <= 0;
    end else begin
        case ({tb, p})
            3'd0: begin
                // subportadora k = t entra en la IFFT
                if (t < 64) begin
                    tb <= 3'd1;
                end else begin
                    tb <= 3'd2;
                end
            end
            default: begin
                tb <= 3'd0;
            end
        endcase

        // señal de reloj para el BRAM
        if (t < 64) begin
            p <= t;
        end else begin
            p <= 3'd0;
        end
    end
end

// salida
reg [7:0] dout;

assign y_k = dout[7];

endmodule
