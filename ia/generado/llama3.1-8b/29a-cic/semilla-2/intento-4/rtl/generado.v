module cic_dec(
    input clk,
    input rst,
    input signed [WIN-1:0] x,
    input x_val,
    output reg signed [WOUT-1:0] y,
    output reg y_val
);

parameter R = 16, N = 4, M = 1, WIN = 16, WOUT = 16;
parameter B = WIN + N*$clog2(R*M);
parameter LATENCIA = N + 2;

reg [B-1:0] ig [N-1:0];
reg [B-1:0] dl [N-1:0][M-1:0];

reg [LATENCIA-1:0] cnt;
reg [WOUT-1:0] y_reg;

always @(posedge clk) begin
    if (rst) begin
        for (int i = 0; i < N; i++) begin
            ig[i] <= 'b0;
        end
        for (int j = 0; j < N; j++) begin
            dl[j] <= '{default: B-1};
        end
    end else if (x_val) begin
        ig[0] <= ig[0] + x;
        dl[0][M-1] <= {dl[0][M-2], ig[0]};
    end
end

always @(posedge clk) begin
    for (int j = 1; j < N; j++) begin
        if (x_val) begin
            ig[j] <= ig[j - 1];
            dl[j][M-1] <= {dl[j][M-2], ig[j]};
        end
    end
end

always @(posedge clk) begin
    if (rst) y_val <= 0;
    else if ((x_val == 0) && (cnt == R)) begin
        cnt <= 0;
        for (int j = N-1; j >= 0; j--) begin
            dl[j][M-1] <= {dl[j][M-2], y_reg};
            y_reg <= {y_reg[WOUT-B:0], ig[j]};
        end
    end else begin
        cnt <= cnt + 1;
    end
end

reg [B-1:0] u;

always @(posedge clk) begin
    if (rst) u <= 'b0;
    else if ((x_val == 0) && (cnt == R)) begin
        for (int j = N-1; j >= 0; j--) begin
            dl[j][M-1] <= {dl[j][M-2], u[B-2:0]};
            u <= ig[j];
        end
    end else if (x_val) begin
        u <= ig[N-1];
    end
end

reg [B-1:0] v;

always @(posedge clk) begin
    if (rst) v <= 'b0;
    else if ((x_val == 0) && (cnt == R)) begin
        for (int j = N-1; j >= 0; j--) begin
            v <= u[B-1];
            u <= {u[B-2:0], dl[j][M-1]};
        end
    end else if (x_val) begin
        v <= u[B-1];
    end
end

assign y = v[WOUT-1:WOUT-B];

always @(posedge clk) begin
    if (rst) y_reg <= 'b0;
    else if ((x_val == 0) && (cnt == R)) y_reg <= {y_reg[WOUT-B:0], dl[0][M-1]};
end

endmodule
