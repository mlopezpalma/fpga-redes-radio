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
    .din({{16{d[63]}, d[63], d[62]}},
        {16{d[61]}, d[61], d[60]},
        {16{d[59]}, d[59], d[58]},
        {16{d[57]}, d[57], d[56]},
        {16{d[55]}, d[55], d[54]},
        {16{d[53]}, d[53], d[52]},
        {16{d[51]}, d[51], d[50]},
        {16{d[49]}, d[49], d[48]}),
    .din({0, 0, 0}, {0, 0, 0}, {0, 0, 0}),
    .waddr({64'b1, 63'd7, 63'd43, 63'd57}, {63'd21}),
    .wdata({AP, -AP, A, -A}, {-A, A, AP, -AP}),
    .dout()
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
                    fft64.din[63] <= d[t];
                    fft64.din[62] <= d[t];
                    fft64.din[61] <= d[t];
                    fft64.waddr[0] <= {64'b1, t};
                    fft64.wdata[0] <= A;
                end
            end
            3'd1: begin
                // pilotos reales +AP en 7 y -AP en 21
                if (t == 7) begin
                    fft64.waddr[0] <= {64'b1, t};
                    fft64.wdata[0] <= AP;
                end else if (t == 21) begin
                    fft64.waddr[0] <= {64'b1, t};
                    fft64.wdata[0] <= -AP;
                end
            end
            3'd2: begin
                // pilotos reales +AP en 43 y -AP en 57
                if (t == 43) begin
                    fft64.waddr[0] <= {64'b1, t};
                    fft64.wdata[0] <= AP;
                end else if (t == 57) begin
                    fft64.waddr[0] <= {64'b1, t};
                    fft64.wdata[0] <= -AP;
                end
            end
            default: begin
                // datos QPSK Gray ±A leídos de d cuando pide = 1
                if (pide == 1) begin
                    fft64.din[63] <= d[t];
                    fft64.din[62] <= d[t];
                    fft64.din[61] <= d[t];
                    fft64.waddr[0] <= {64'b1, t};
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
always @(posedge clk) begin
    if (rst_n == 0) begin
        tb <= 3'd0;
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
    end
end

// señal de reloj para el BRAM
always @(posedge clk) begin
    if (rst_n == 0) begin
        p <= 3'd0;
    end else begin
        case ({tb, p})
            3'd0: begin
                // subportadora k = t entra en la IFFT
                if (t < 64) begin
                    p <= 3'd1;
                end else begin
                    p <= 3'd2;
                end
            end
            default: begin
                p <= 3'd0;
            end
        endcase
    end
end

// señal de reloj para el dato de entrada d
always @(posedge clk) begin
    if (rst_n == 0) begin
        t <= 0;
    end else begin
        case ({tb, p})
            3'd0: begin
                // subportadora k = t entra en la IFFT
                if (t < 64) begin
                    t <= t + 1;
                end else begin
                    t <= 64;
                end
            end
            default: begin
                t <= 0;
            end
        endcase
    end
end

always @(posedge clk) begin
    if (rst_n == 0) begin
        ent_val <= 0;
    end else begin
        case ({tb, p})
            3'd2: begin
                // prefijo de 16 con BRAM
                ent_val <= 1;
            end
            default: begin
                ent_val <= 0;
            end
        endcase
    end
end

// instanciar modelo.py para comparar salida con modelo
model model (
    .d(d),
    .y_k(y_k)
);

endmodule
