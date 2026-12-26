module nco_fase #(parameter N=32, parameter P=12, parameter A=16) (
    input clk,
    input rst,
    input [N-1:0] fcw,
    input [P-1:0] desfase,
    output signed [A-1:0] seno,
    output signed [A-1:0] coseno
);

reg [P-2:0] fase;
reg signed [A-1:0] tabla_cuarto [1<<(P-2)-1:0];

initial begin
    for (int i = 0; i < 1 << (P - 2); i++) begin
        tabla_cuarto[i] = $signed($random(A))[$signed($random(2**A) + (1 << A/2))];
    end
end

always @(posedge clk) begin
    if (rst) begin
        fase <= '0;
    end else begin
        fase <= (fase + fcw[N-1]) >> P;
    end
end

reg signed [A-1:0] seno_reg, coseno_reg;

always @(posedge clk) begin
    case ({fase[P-2:0]})
        default: begin
            seno_reg <= tabla_cuarto[fase[P-1]];
            coseno_reg <= -tabla_cuarto[fase[P-1]];
        end
    endcase
end

assign seno = seno_reg;
assign coseno = coseno_reg;

always @(posedge clk) begin
    if (rst) begin
        desfase <= '0;
    end else begin
        desfase <= (desfase + fcw[N-1]) >> P;
    end
end

endmodule
