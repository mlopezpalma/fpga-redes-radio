module mlp_p4 (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [63:0] ent_dato,
    output reg listo,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [31:0] punt
);

parameter N0 = 576;
parameter N1 = 256;
parameter N2 = 4;

reg [31:0] w1_hex[N0*N1/4-1:0];
reg [31:0] w2_hex[N1*N2/4-1:0];
reg [31:0] b1_hex[N1/4-1:0];
reg [31:0] b2_hex[N2/4-4:0];

initial begin
    // Simulate loading weights from file (w1.hex, w2.hex, b1.hex, b2.hex)
    $readmemh("rtl/w1.hex", w1_hex);
    $readmemh("rtl/w2.hex", w2_hex);
    $readmemh("rtl/b1.hex", b1_hex);
    $readmemh("rtl/b2.hex", b2_hex);
end

reg [31:0] x[N0-1:0];
reg [N1-1:0] h1, h2;
reg [N2-1:0] y;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        listo <= 0;
        val_sal <= 0;
        clase <= 4'b0000;
        punt <= 32'd0;
        h1 <= 32'd0;
        h2 <= 32'd0;
        y <= 32'd0;
    end else if (ent_val) begin
        // Load input data into x
        for (integer i = 0; i < N0; i = i + 8) begin
            x[i/8] <= ent_dato[7*i+6:7*i];
        end

        // First layer computation
        for (integer j = 0; j < N1; j = j + 4) begin
            integer idx;
            h1[j/4] <= 32'd0;
            for (integer i = 0; i < N0; i = i + 8) begin
                idx = {7'b0, i, 2'b0} + {7'b0, j, 2'b0};
                h1[j/4] <= h1[j/4] + w1_hex[idx][31:0];
            end
            h1[j/4] <= h1[j/4] + b1_hex[j/4];
        end

        // Second layer computation
        for (integer j = 0; j < N2; j = j + 1) begin
            integer idx;
            y[j] <= 32'd0;
            for (integer i = 0; i < N1; i = i + 4) begin
                idx = {7'b0, i, 2'b0} + {7'b0, j, 2'b0};
                y[j] <= y[j] + w2_hex[idx][31:0];
            end
            y[j] <= y[j] + b2_hex[j];
        end

        // Output layer computation and classification
        val_sal <= 1;
        for (integer j = 0; j < N2-1; j = j + 1) begin
            if ((y[j] > y[j+1]) || (j == N2-2)) begin
                clase <= 4'b0000 + j;
            end
        end

        // Calculate output value and score
        punt <= y[3];
        listo <= 1;
    end else begin
        val_sal <= 0;
        listo <= 0;
    end
end

endmodule
