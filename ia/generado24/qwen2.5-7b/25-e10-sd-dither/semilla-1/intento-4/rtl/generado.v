module sd_dither #(
    parameter W=16,
    parameter G=5,
    parameter DB=17
) (
    input logic clk, rst,
    input logic [W-1:0] x,
    output logic y
);
    localparam BI = W + G;
    logic [BI-1:0] w1;
    logic [DB-1:0] d;
    logic yn;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            w1 <= 0;
            y <= 0;
        end else begin
            // Ensure x is properly handled to avoid X states
            d <= {{DB{1'b0}}, x[0]} - (1 << (DB - 1));
            yn <= w1 + d >= 0 ? 1'b1 : 1'b0;
            y <= yn;
            w1 <= env_w1(w1, x, yn);
        end
    end

    function logic [BI-1:0] env_w1 (
        input [BI-1:0] w1_in,
        input [W-1:0] x_in,
        input yn_in
    );
        // Ensure the result is within the correct range
        return (w1_in + int'(x_in) - (yn_in ? 1 : -1) << (W - 1)) % (1 << BI);
    endfunction

endmodule
