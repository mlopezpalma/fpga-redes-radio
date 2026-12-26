module correlador_binario #(parameter LN = 6, B = 8, W = B + LN + 1) (
    input clk,
    input rst,
    output val,
    input signed [B-1:0] x,
    output signed [W-1:0] y,
    output listo
);

reg [LN-1:0] coeficientes;
reg [W-1:0] producto;
reg [W-1:0] acumulado;
reg [W-1:0] signo;

always @(posedge clk) begin
    if (rst) begin
        coeficientes <= 0;
        producto <= 0;
        acumulado <= 0;
        signo <= 0;
    end else begin
        val <= 1'b1;
        if (x != 0) begin
            producto <= x * signo;
            acumulado <= acumulado + producto;
            coeficientes <= coeficientes + 1;
            signo <= ~signo; // cambia el signo cada vez que se suma un nuevo producto
        end else begin
            val <= 1'b0;
        end
    end

    if (coeficientes == LN) begin
        y <= acumulado;
        listo <= 1'b1;
        coeficientes <= 0;
        producto <= 0;
        acumulado <= 0;
        signo <= 0;
    end
end

endmodule
