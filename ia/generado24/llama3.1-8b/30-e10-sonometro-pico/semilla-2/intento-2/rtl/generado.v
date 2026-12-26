module sonometro_pico #(parameter W=16, K=12) (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg signed [W-1:0] nivel,
    output reg signed [W-1:0] pico,
    output reg niveles_val
);

reg signed [2*W+K-1:0] sum_x;

always @(posedge clk) begin
    if (rst) begin
        sum_x <= 0;
        niveles_val <= 0;
    end else begin
        sum_x[2*W+K-1:0] <= sum_x[2*W+K-2:0] + x * x;
    end
end

reg signed [2*W+K-1:0] max_x;

always @(posedge clk) begin
    if (rst) begin
        max_x <= 0;
    end else begin
        max_x[2*W+K-1:0] <= max_x[2*W+K-2:0];
        if (x * x > max_x[2*W+K-2]) begin
            max_x[2*W+K-1] <= 1;
            max_x[2*W+K-2:0] <= {max_x[2*W+K-3:0], 0};
        end else begin
            max_x[2*W+K-1] <= 0;
        end
    end
end

reg signed [F-1:0] tabla[F];

initial begin
    for (int i = 0; i < 2**F; i++) begin
        tabla[i] = $signed($clog2(1 + (i + 0.5) / 2**6));
    end
end

reg signed [W-1:0] nivel_reg, pico_reg;

always @(posedge clk) begin
    if (rst) begin
        niveles_val <= 0;
    end else begin
        if ((sum_x[2*W+K-1:0] >> (2*W+K)) == 1) begin
            niveles_val <= 1;
            nivel_reg <= $signed(sum_x[2*W+K-1]);
            pico_reg <= $signed(max_x[2*W+K-1]);
        end else begin
            niveles_val <= 0;
        end
    end
end

always @(posedge clk) begin
    if (rst) begin
        nivel <= 0;
        pico <= 0;
    end else begin
        if (niveles_val == 1) begin
            nivel <= nivel_reg >> S;
            pico <= pico_reg >> S;
        end
    end
end

reg [W-1:0] log2;

always @(posedge clk) begin
    if (rst) begin
        log2 <= 0;
    end else begin
        if (niveles_val == 1) begin
            log2 <= tabla[max_x[2*W+K-1]];
        end
    end
end

reg [W-1:0] ofs;

always @(posedge clk) begin
    if (rst) begin
        ofs <= 0;
    end else begin
        if (niveles_val == 1) begin
            ofs <= k + 2*W - 3;
        end
    end
end

reg [W-1:0] lr;

always @(posedge clk) begin
    if (rst) begin
        lr <= 0;
    end else begin
        if (niveles_val == 1) begin
            lr <= ((log2 << F) + ofs - 3);
        end
    end
end

reg [W-1:0] db;

always @(posedge clk) begin
    if (rst) begin
        db <= 0;
    end else begin
        if (niveles_val == 1) begin
            db <= lr * C + 2**S - 1 >> S;
        end
    end
end

reg [W-1:0] nivel_db, pico_db;

always @(posedge clk) begin
    if (rst) begin
        nivel_db <= 0;
        pico_db <= 0;
    end else begin
        if (niveles_val == 1) begin
            nivel_db <= db << S;
            pico_db <= db << S;
        end
    end
end

assign nivel = (nivel_db + W - 1) >> W;
assign pico = (pico_db + W - 1) >> W;

reg [W-1:0] nivel_pico_diff;

always @(posedge clk) begin
    if (rst) begin
        niveles_val <= 0;
    end else begin
        if (niveles_val == 1) begin
            nivel_pico_diff <= pico_db - nivel_db;
        end
    end
end

reg [W-1:0] C;

initial begin
    C = round(10 * $log10(2) * 16 * 2**S / 2**F);
end

endmodule
