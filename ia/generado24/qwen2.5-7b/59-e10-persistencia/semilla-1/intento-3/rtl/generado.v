module persistencia #(
    parameter K=3
) (
    input clk,
    input rst,
    input val,
    input [1:0] clase,
    output reg val_sal,
    output reg alarma,
    output [1:0] tipo
);

reg prev_clase;
reg [K-1:0] n;
reg alarma_reg;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        prev_clase <= 2'b00;
        n <= 3'b000;
        alarma_reg <= 0;
        val_sal <= 0;
        tipo <= 2'b00;
    end else begin
        if (val) begin
            if (clase == prev_clase) begin
                n <= n + 1;
                if (n == K) begin
                    alarma_reg <= clase != 0;
                    if (alarma_reg) tipo <= clase;
                end else if (alarma_reg && clase == 2'b00) begin
                    alarma_reg <= 0;
                    n <= 3'b000;
                end
            end else begin
                n <= 3'b001;
                prev_clase <= clase;
            end
        end
    end
end

assign val_sal = alarma_reg;
assign alarma = alarma_reg;

endmodule
