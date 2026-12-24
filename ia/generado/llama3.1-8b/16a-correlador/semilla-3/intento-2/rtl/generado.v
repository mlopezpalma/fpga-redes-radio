module correlador(
    input  logic clk,
    input  logic rst,
    output logic val,
    input  signed [B-1:0] x,
    output signed [W-1:0] y,
    output logic listo
);

parameter LN = 6;
parameter B = 8;
parameter W = 2*B + LN;
parameter N = (1 << LN); // calcula el valor de N

logic signed [B-1:0] c;
logic signed [W-1:0] p;
logic signed [W-1:0] acum;

reg [(LN+1):0] k_reg, k_next;
reg [(B-1):0] c_reg, c_next;
reg [W-1:0] x_reg, p_reg, acum_reg;

always @(posedge clk)
begin
    if (rst)
        begin
            k_reg <= 0;
            c_reg <= 0;
            x_reg <= 0;
            p_reg <= 0;
            acum_reg <= 0;
            listo <= 1'b0;
        end
    else
        begin
            k_next <= k_reg + 1;
            c_next <= c_reg;
            x_reg <= x;
            listo <= 1'b0;

            if (k_reg == N-1) // comprobamos si hemos llegado al final del bloque
                begin
                    p <= c_reg * x_reg;
                end
            else
                begin
                    p <= p_reg;
                end

            if ((k_reg + 1) % N == 0)
                begin
                    acum <= acum_reg + p;
                    listo <= 1'b1;
                end
            else
                begin
                    acum <= acum_reg;
                end
        end
end

always @(posedge clk)
begin
    if (rst)
        c <= 0;
    else
        c <= $readmemh("coef.hex")[k_next];
end

assign y = acum;

assign val = ~listo;

initial begin
    // cargamos los coeficientes del ROM
    $readmemh("coef.hex", coef);
end

logic signed [B-1:0] coef [N];

endmodule
