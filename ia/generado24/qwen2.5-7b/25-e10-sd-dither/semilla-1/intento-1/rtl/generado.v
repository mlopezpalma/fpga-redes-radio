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
    logic fs;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            w1 <= 0;
            y <= 0;
            fs <= 1 << (W - 1);
        end else begin
            d <= {DB{x[0]}} - (1 << (DB - 1));
            yn <= w1 + d >= 0 ? 1'b1 : 1'b0;
            y <= yn;
            w1 <= env_w1(w1, x, yn);
        end
    end

    function logic [BI-1:0] env_w1;
        input [BI-1:0] w1_in;
        input [W-1:0] x_in;
        input yn_in;
        begin
            env_w1 = (w1_in + int(x_in) - fs * yn_in) % (1 << BI);
        end
    endfunction

endmodule
