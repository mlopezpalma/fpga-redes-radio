module correlador_umbral #(
    parameter LN=6, B=8, W=2*B+LN, UMBRAL=259416
) (
    input clk,
    input rst,
    input val,
    input signed [B-1:0] x,
    output reg listo,
    output reg y,
    output reg det
);
    localparam N = 2**LN;
    reg [W-1:0] c[W/N-1:0];
    reg [N-1:0] sum[N-1:0];
    reg [W-1:0] acc;

    initial begin
        $readmemh("coef.hex", c);
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            listo <= 0;
            det <= 0;
            y <= 0;
            sum <= 0;
            acc <= 0;
        end else begin
            if (val && !listo) begin
                for (int i = 0; i < N; i++) begin
                    acc <= acc + c[i] * x;
                    sum[i / LN] <= sum[i / LN] + x;
                end
                listo <= 1;
            end else if (!val && listo) begin
                for (int i = 0; i < N; i++) begin
                    sum[i / LN] <= 0;
                end
                listo <= 0;
            end
            y <= acc;
            det <= (acc > UMBRAL);
        end
    end

endmodule
