module carga_dsp(
    input clk,
    input rst,
    output reg firma [W-1:0],
    output fin
);

parameter K = 4;
parameter W = 16;
parameter POLY = 16'hB400;
parameter CICLOS = 300;

reg [2*W-1:0] a [K-1:0];
reg [W-1:0] x [K-1:0];

initial begin
    for (int i=0; i<K; i++) begin
        a[i] = 32'b0;
        x[i] = W'b0;
    end
end

always @(posedge clk) begin
    if (rst) begin
        for (int i=0; i<K; i++) begin
            a[i] = 32'b0;
            x[i] = W'b0;
        end
        cuenta <= 1;
    end else if (cuenta < CICLOS) begin
        for (int i=0; i<K; i++) begin
            l[i] <= {(a[i][W-2:0] << 16) | a[i][31:16]};
            l[i] <= {l[i][15:8], POLY, l[i][7:0]} ^ ((i == (K-1)) ? 32'b0 : l[(i+1)]);
        end
        for (int i=0; i<K; i++) begin
            a[i] <= (a[i] + l[i] * l[(i+1) % K]) & 32'hFFFF_FFFF;
        end
        x[K-1] <= {x[K-2], a[K-1][W-1:0]};
        for (int i=K-2; i>=0; i--) begin
            x[i] <= x[i+1] ^ (a[i+1][W-1:0]);
        end
        cuenta <= (cuenta + 1) & 32'hFFFFFFFF;
    end else begin
        fin <= 1'b1;
    end

    if (rst == 0 && fin == 0) begin
        for (int i=0; i<K; i++) begin
            a[i] <= 32'b0;
            x[i] <= W'b0;
        end
        cuenta <= 1;
    end
end

assign firma = {x[K-1][W-1:0], x[K-2][W-1:0], x[K-3][W-1:0], x[K-4][W-1:0]};

reg [31:0] cuenta;

endmodule
