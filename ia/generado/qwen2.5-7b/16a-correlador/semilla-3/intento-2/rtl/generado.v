module correlador #(parameter LN=6, parameter B=8, parameter W=2*B+LN) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire [B-1:0] x,
    output reg [W-1:0] y,
    output reg listo
);
    localparam N = 2**LN;
    reg [LN-1:0] k;
    reg [B-1:0] c[N-1:0];
    reg [B-1:0] p2;
    reg [W-1:0] accu;

    always @(posedge clk) begin
        if (rst) begin
            k <= 0;
            accu <= 0;
            listo <= 0;
        end else if (val) begin
            if (k < N-1) begin
                p2 <= c[k] * x;
                k <= k + 1;
            end else begin
                accu <= accu + p2;
                k <= 0;
                listo <= 3; // Se espera el tercer flanco de clk para que listo valga 1
            end
        end else if (k == N-1 && val) begin
            y <= accu;
            listo <= 2; // Se espera el segundo flanco de clk para que listo valga 1
        end else begin
            listo <= listo;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            k <= 0;
            accu <= 0;
            p2 <= 0;
        end else if (k < N-1 && val) begin
            p2 <= c[k] * x;
        end
    end

    initial begin
        $readmemh("coef.hex", c);
    end
endmodule
