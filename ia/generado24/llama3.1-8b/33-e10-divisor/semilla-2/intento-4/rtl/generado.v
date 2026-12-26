module divisor #(parameter WX = 24, WN = 15)
(
    input wire clk,
    input wire rst,
    input wire inicio,
    input wire [WX-1:0] x,
    input wire [WN-1:0] n,
    output reg listo,
    output reg [WX-1:0] q
);

reg [WX-1:0] acumulado;
reg [WX+1:0] aux;

always @(posedge clk)
begin
    if (rst)
        begin
            acumulado <= 0;
            listo <= 0;
            aux <= {1'b0, x};
        end
    else if (inicio)
        begin
            listo <= 0;
            acumulado <= x;
            aux <= {1'b0, x};
        end
    else
        begin
            if (aux[WX+1] == 1'b1) // Accedemos al bit WX+1 de 'aux'
                begin
                    acumulado <= {acumulado[WX-1:0], n};
                    aux <= {1'b0, aux[WX:0]};
                end
            else
                begin
                    if (acumulado < n)
                        begin
                            listo <= 0;
                            acumulado <= acumulado + n;
                            aux <= {{aux[WX+1]}, aux[WX-1:0] + 1};
                        end
                    else
                        begin
                            listo <= 1;
                            acumulado <= acumulado - n;
                            if (acumulado < 0) aux <= {1'b0, acumulado}; // Si el resultado de la resta es negativo, se establece en cero.
                            else aux <= {aux[WX+1], acumulado};
                        end
                end
        end
end

assign q = (acumulado == 0) ? ({WX{1'b1}}) : acumulado;

endmodule
