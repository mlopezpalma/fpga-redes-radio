module correlador_umbral #(parameter LN=6, B=8, W=2*B+LN, UMBRAL=259416) (
    input clk,
    input rst,
    input val,
    input signed [B-1:0] x,
    output reg y,
    output reg listo,
    output reg det
);
    parameter N = 2**LN;
    localparam W_MAX = (1 << B) - 1;

    reg [W-1:0] c[W/N-1:0];
    integer i, j, k;

    initial begin
        $readmemh("coef.hex", c); // Read coefficients from file
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            listo <= 0;
            det <= 0;
        end else begin
            if (val) begin
                k = 0;
                for (i = 0; i < N; i = i + 1) begin
                    y <= y + c[k] * x;
                    k = k + 1;
                end
                listo <= 1;
            end else if (k != 0) begin
                k = 0;
                y <= 0;
                listo <= 0;
                det <= 0; // Reset det when val is not active
            end
        end

        if (~val && ~rst && k >= N-1) begin
            #3 listo <= 0; // Listo registered in the third clock edge after the last sample
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            det <= 0;
        end else if (listo && k >= N-1) begin
            det <= (y > UMBRAL);
        end
    end
endmodule
