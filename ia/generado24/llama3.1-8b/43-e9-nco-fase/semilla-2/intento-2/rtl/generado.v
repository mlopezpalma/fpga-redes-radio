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
        fase <= ((fase + 1 << P) >> P) + {P{fcw[N-1]}}[P-1:0];
    end
end

always @(posedge clk) begin
    case ({fase[P-2:0]})
        default: begin
            seno <= tabla_cuarto[fase[P-1]];
            coseno <= -tabla_cuarto[fase[P-1]];
        end
    endcase
end

assign {seno, coseno} = {{signed'(tabla_cuarto[{fase[P-2:0]}]), signed'(-tabla_cuarto[{fase[P-2:0]}])}};
assign desfase <= (desfase + 1 << P) >> P;

endmodule
