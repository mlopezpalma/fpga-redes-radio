module prioridad #(parameter N = 4) (
    input   clk, 
    input   rst,
    input [N-1:0] req,
    output reg [N-1:0] gnt
);

reg [N-1:0] peticion_anterior;
always @(posedge clk)
begin
    if (rst)
        gnt <= 0;
    else
    begin
        // Buscar el índice más bajo que pide
        for (int i = N-1; i >= 0; i--)
            if (req[i])
                gnt <= (1 << i);
    end
end

endmodule
