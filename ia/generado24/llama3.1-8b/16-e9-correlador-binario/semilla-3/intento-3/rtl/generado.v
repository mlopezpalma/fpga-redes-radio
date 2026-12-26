module correlador_binario #(parameter LN = 6, B = 8, W = B + LN + 1) (
    input clk,
    input rst,
    output val,
    input signed [B-1:0] x,
    output reg signed [W-1:0] y,
    output listo
);

reg [LN-1:0] coeficientes;
reg [W-1:0] producto;
reg [W-1:0] acumulado;
reg [W-1:0] signo;

reg val_int;
reg listo_int;

always @(posedge clk) begin
    if (rst) begin
        coeficientes <= 0;
        producto <= 0;
        acumulado <= 0;
        signo <= 0;
        val_int <= 0;
        listo_int <= 0;
    end else begin
        if (x != 0) begin
            producto <= x * signo;
            acumulado <= acumulado + producto;
            coeficientes <= coeficientes + 1;
            signo <= ~signo; // cambia el signo cada vez que se suma un nuevo producto
            val_int <= 1'b1;
        end else begin
            val_int <= 0;
        end

        if (coeficientes == LN) begin
            y <= acumulado;
            listo_int <= 1'b1;
            coeficientes <= 0;
            producto <= 0;
            acumulado <= 0;
            signo <= 0;
        end
    end
end

assign val = val_int;
assign listo = listo_int;

endmodule
