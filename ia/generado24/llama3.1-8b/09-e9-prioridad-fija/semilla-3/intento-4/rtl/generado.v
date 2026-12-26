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
        begin
            gnt <= 0;
            peticion_anterior <= 0;
        end
    else
    begin
        // Buscar el índice más bajo que pide y no haya pedido antes
        for (int i = N-1; i >= 0; i--)
            if (req[i] && !(peticion_anterior[i]))
                gnt <= (1 << i);
        peticion_anterior <= req;
    end
end

always @(posedge clk)
begin
    if (!rst)
        begin
            for (int i = 0; i < N; i++)
                assert ((gnt & (1 << i)) == 0) || (req[i] != 0);
            assert ((gnt != 0) == (req != 0));
        end
end

endmodule
