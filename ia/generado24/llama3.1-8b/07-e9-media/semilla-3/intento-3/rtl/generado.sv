module media_ventana #(parameter W=12, parameter N=8, parameter ARQ=2)
(
    input clk,
    input rst,
    input ent_val,
    input signed [W-1:0] x,
    output reg sal_val,
    output signed [W-1:0] y
);

// Instancia de suma_ventana
suma_ventana #(W, N, ARQ) suma (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .x(x),
    .sal_val(suma.sal_val),
    .y(suma.y)
);

// Calcula la media de ventana
always @(posedge clk)
begin
    if (rst || !ent_val) begin
        sal_val <= 0;
    end else begin
        // Desplaza aritméticamente y registra
        y <= {((suma.y + N/2) >> ARQ), {(ARQ{1'b0})}};
        sal_val <= 1;
    end
end

endmodule
