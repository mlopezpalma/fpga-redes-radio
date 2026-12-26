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
        fase <= (fase + ((fcw[N-1] ? {P{1'b1}} : 1) << P)) >> P;
    end
end

always @(posedge clk) begin
    if (rst) begin
        seno <= '0;
        coseno <= '0;
    end else begin
        case ({fase[P-2:0]})
            default: begin
                seno <= tabla_cuarto[fase[P-1]];
                coseno <= -tabla_cuarto[fase[P-1]];
            end
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        desfase <= '0;
    end else begin
        desfase <= desfase + (fcw[N-1] ? {P{1'b1}} : 1);
    end
end

assign seno = signed'(seno >> A/2 << A/2);
assign coseno = signed'(coseno >> A/2 << A/2);

endmodule
