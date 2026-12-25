module prioridad #(parameter N=4)
(
    input wire clk,
    input wire rst,
    input wire [N-1:0] req,
    output reg [N-1:0] gnt
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        gnt <= 0;
    end else begin
        integer i;
        for (i = 0; i < N; i = i + 1) begin
            if (req[i]) begin
                gnt <= {N{1'b0}} | ({N{1'b1}} << i);
                break;
            end
        end
    end
end

endmodule
