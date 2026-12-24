module correlador #(parameter LN=6, parameter B=8, parameter W=2*B+LN) (
    input clk,
    input rst,
    input val,
    input signed [B-1:0] x,
    output reg signed [W-1:0] y,
    output reg listo
);

localparam N = 2**LN;

// ROM para los coeficientes
reg [B-1:0] c[N-1:0];
integer i;

initial begin
    $readmemh("coef.hex", c);
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        listo <= 0;
        y <= 0;
        k <= 0; // Aseguramos que k sea un registro
    end else begin
        if (~val) begin
            k <= 0;
            y <= 0;
        end else begin
            if (k < N-1) begin
                c[k] <= c[k];
                x <= x;
                k <= k + 1;
            end else begin
                for (i = 0; i < N; i = i + 1) begin
                    reg signed [W-1:0] p2;
                    if (k == N-1) begin
                        p2 <= c[k] * x;
                    end else begin
                        p2 <= {p2[W-2:0], p2[W-1]};
                    end
                    y <= y + p2;
                end
                k <= 0; // Reiniciamos k al final del bloque
                listo <= 1;
            end
        end
    end
end

endmodule
