module decisor_qam16 (
    input wire clk,
    input wire rst,
    input signed [15:0] zi, zq,
    input wire z_val,
    input unsigned [15:0] umbral,
    output reg [3:0] d,
    output reg d_val
);
    reg hi_zi, lo_zi, hi_zq, lo_zq;
    reg signed [15:0] abs_zq;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            d <= 4'b0000;
            d_val <= 0;
            hi_zi <= 0;
            lo_zi <= 0;
            hi_zq <= 0;
            lo_zq <= 0;
        end else if (z_val) begin
            abs_zq <= zq;
            hi_zi <= zi < 0;
            lo_zi <= abs_zq < umbral;
            hi_zq <= zq < 0;
            lo_zq <= abs_zq < umbral;
            d <= {hi_zq, hi_zq, lo_zq, lo_zq};
            d_val <= 1;
        end else if (d_val) begin
            d_val <= 0;
        end
    end

endmodule
