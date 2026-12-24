module ofdm_tx #(parameter A=16384, parameter AP=23170) (
    input wire clk,
    input wire rst_n,
    input wire [63:0] d,
    output reg [A-1:0] x,
    output reg ent_val
);
    localparam N = 64;
    reg [N-1:0] k;
    reg [AP-1:0] p;
    reg [5:0] bram_addr;
    reg [31:0] bram_data;
    reg [63:0] y_k;

    ifft64 #(.A(A), .N(N)) ifft (
        .clk(clk),
        .rst_n(rst_n),
        .ent_val(ent_val),
        .k(k),
        .y(y_k)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x <= 0;
            ent_val <= 0;
            k <= 0;
            p <= 0;
            bram_addr <= 0;
        end else begin
            if (k < N-1) begin
                if (k < 64) begin
                    y_k <= {27{d[k]}};
                    x <= y_k;
                    ent_val <= 1;
                    k <= k + 1;
                end else if (k == 64) begin
                    bram_addr <= d[56:0];
                    x <= y_k;
                    ent_val <= 1;
                    k <= k + 1;
                end else if ((k >= 7 && k < 21) || (k >= 43 && k < 58)) begin
                    p <= AP;
                    x <= {p, d[k-6]};
                    ent_val <= 0;
                    k <= k + 1;
                end else if ((k > 21 && k < 7) || (k > 58 && k < 43)) begin
                    p <= -AP;
                    x <= {p, d[k-6]};
                    ent_val <= 0;
                    k <= k + 1;
                end else if (k == 64) begin
                    bram_addr <= 0;
                    x <= y_k;
                    ent_val <= 1;
                    k <= k + 1;
                end else begin
                    x <= {bram_data, 63'b0};
                    ent_val <= 0;
                    k <= k + 1;
                end
            end else if (k == N) begin
                x <= y_k;
                ent_val <= 0;
                k <= 0;
            end
        end
    end

endmodule
