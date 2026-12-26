module suavizado #(parameter W = 16, parameter K = 4) (
    input clk,
    input rst,
    input signed [W-1:0] x,
    output signed [W-1:0] val_ent,
    output signed [W-1:0] val_sal,
    output signed [W+K-1:0] y
);

reg signed [W+K-1:0] s; // estado del filtro

always @(posedge clk) begin
    if (rst) begin
        s <= 0;
    end else begin
        s <= s + x - (s >> K);
    end
end

assign val_ent = x;

reg signed [W-1:0] y_reg; // salida del filtro, calculada en cada ciclo de reloj

always @(posedge clk) begin
    if (rst) begin
        y_reg <= 0;
    end else begin
        y_reg <= (s + {1'b0, s[W-1:K+1]}) >> K;
    end
end

assign val_sal = y_reg;

endmodule // suavizado
