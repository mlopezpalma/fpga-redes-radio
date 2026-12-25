module mac #
(
    parameter W = 16,
    parameter G = 8,
    parameter FO = 15
)
(
    input  wire clk,
    input  wire rst,
    output reg val,
    output reg ult,
    input  signed [2 * W + G - 1 : 0] a,
    input  signed [2 * W + G - 1 : 0] b,
    output reg signed [W - 1 : 0] y,
    output reg val_sal,
    output reg desb
);

reg signed [W - 1 : 0] acumulado;
reg signed [W - 1 : 0] producto;

always @ (posedge clk)
begin
    if (rst)
        begin
            acumulado <= 0;
            val <= 0;
            ult <= 0;
        end
    else
        begin
            if (val)
                begin
                    producto = a * b;
                    if ((producto >> (2 * W - FO)) != 0)
                        producto = (1 << (W + G - 1)) - 1;
                    acumulado <= acumulado + producto;
                    val <= 0;
                    ult <= 0;
                end
            else if (ult)
                begin
                    if ((acumulado >> (2 * W - FO)) != 0)
                        begin
                            y <= (1 << (W - 1)) - 1;
                            desb <= 1;
                            val_sal <= 1;
                        end
                    else
                        begin
                            y <= acumulado;
                            desb <= 0;
                            val_sal <= 0;
                        end
                end
        end
end

always @ (posedge clk)
begin
    if (!rst && !val && ult)
        val <= 1;
end

always @ (posedge clk)
begin
    if (rst || !val)
        ult <= 0;
    else if (val)
        ult <= 1;
end

reg signed [W - 1 : 0] redondeado;

always @(a, b)
begin
    producto = a * b;
    if ((producto >> (2 * W - FO)) != 0)
        producto = (1 << (W + G - 1)) - 1;
    redondeado = producto;
end

reg signed [W - 1 : 0] resultado;

always @ (posedge clk)
begin
    if (!rst && !val && ult)
        begin
            resultado <= redondeado;
            val <= 0;
            ult <= 0;
        end
end

always @(posedge clk)
begin
    if (!rst && !val && ult)
        acumulado <= resultado;
end

reg signed [W - 1 : 0] y_temp;

always @ (posedge clk)
begin
    if (!rst && !val && ult)
        begin
            y_temp <= resultado;
            val <= 0;
            ult <= 0;
        end
end

always @(posedge clk)
begin
    if ((acumulado >> (2 * W - FO)) != 0)
        begin
            y <= (1 << (W - 1)) - 1;
            desb <= 1;
            val_sal <= 1;
        end
    else
        begin
            y <= acumulado;
            desb <= 0;
            val_sal <= 0;
        end
end

endmodule
