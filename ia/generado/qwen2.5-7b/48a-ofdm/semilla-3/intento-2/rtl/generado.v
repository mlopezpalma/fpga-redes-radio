module ofdm_tx #(parameter A=16384, AP=23170) (
    input wire clk,
    input wire rst_n,
    input wire [6:0] t,
    input wire p_request,
    output reg ent_val,
    output reg [A-1:0] y_k,
    input wire [55:0] d
);
    // Instance of ifft64
    ifft64 #(.N(64)) ifft64_inst (
        .clk(clk),
        .rst(rst_n),  // Assuming rst is the same as rst_n for simplicity
        .t(t),
        .p_request(p_request),
        .ent_val(ent_val),
        .y_k(y_k)
    );

    // BRAM for pre-filling
    reg [A-1:0] bram_data [63:0];
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < 64; i = i + 1) begin
                bram_data[i] <= 64'b0;
            end
        end else if (t >= 64) begin
            for (int i = 48; i < 64; i = i + 1) begin
                bram_data[i] <= d[55:0];
            end
            for (int i = 0; i < 64; i = i + 1) begin
                bram_data[i] <= d[55:0];
            end
        end
    end

    // Read from BRAM during IFFT processing
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < A; i = i + 1) begin
                y_k[i] <= 0;
            end
        end else if (t < 64 && ent_val == 1) begin
            y_k[27:37] <= {8{1'b0}}; // Nulls
            y_k[7] <= d[AP-1:56]; // Real pilots at -AP
            y_k[43] <= d[55:0]; // Real pilots at +AP
            y_k[57] <= d[AP-1:56]; // Real pilots at -AP
            y_k[21] <= ~d[55:0]; // Complex conjugate of +AP pilot
        end else if (t >= 64) begin
            ent_val <= 0;
        end
    end

endmodule
