module carga_misr #(
    parameter K = 4,
    parameter W = 16,
    localparam POLY = 16'hB400,
    localparam CICLOS = 300
) (
    input wire clk,
    input wire rst,
    output reg [W-1:0] firma,
    output reg fin
);
    reg [K-1:0] l;
    reg [W-1:0] m, x;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer i = 0; i < K; i = i + 1) begin
                l[i] <= 1'b1;
            end
            m <= 0;
            x <= 0;
            firma <= 0;
            fin <= 0;
        end else begin
            if (CICLOS != 0 && $countones(m) == CICLOS) begin
                firma <= m;
            end

            for (integer i = 0; i < K; i = i + 1) begin
                l[i] <= {l[i][W-2:0], 1'b0} ^ (m & 1 ? POLY : 0);
            end

            m <= l[K-1] ^ x[K-1];
            x[0] <= 0;
            for (integer i = 1; i < K; i = i + 1) begin
                x[i] <= x[i-1] ^ l[i-1];
            end

            if (CICLOS != 0 && $countones(m) == CICLOS) begin
                fin <= 1;
            end
        end
    end
endmodule
