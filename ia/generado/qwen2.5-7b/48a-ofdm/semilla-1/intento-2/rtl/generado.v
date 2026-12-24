module ofdm_tx #(
    parameter A=16384,
    parameter AP=23170
) (
    input clk,
    input rst_n,
    input [5:0] d,
    input p_request,
    output reg ent_val,
    output reg [A-1:0] y_k,
    input t
);
    
    // BRAM for storing and reading data
    reg [63:0] bram_data [0:2*64-1];
    
    // Instance of ifft64 module (assuming it is available in the library)
    ifft64 #(.N(64)) ifft (
        .clk(clk),
        .rst_n(rst_n),
        .k(t < 64 ? t : 0),
        .ent_val(t < 64),
        .y_k(y_k)
    );

    // BRAM logic
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bram_data <= '{default: 0};
        end else if (p_request && t >= 64) begin
            for (integer i = 48; i < 64; i = i + 1) begin
                bram_data[i] <= d;
            end
            for (integer i = 0; i < 64; i = i + 1) begin
                bram_data[i] <= d;
            end
        end else if (t < 64 && p_request) begin
            // Write to BRAM with specific indices
            bram_data[27 + t] <= d;
            bram_data[37 + t] <= ~d; // Assuming QPSK Gray encoding
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ent_val <= 0;
        end else if (t < 64 && p_request) begin
            ent_val <= 1;
        end else if (t >= 64) begin
            ent_val <= 0;
        end
    end

endmodule
