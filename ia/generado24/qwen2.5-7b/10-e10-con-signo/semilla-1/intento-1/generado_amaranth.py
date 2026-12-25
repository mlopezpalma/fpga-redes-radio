module ordenacion (
    input clk,
    input rst,
    input ent_val,
    input signed [47:0] ent,
    output reg sal_val,
    output signed [47:0] sal
);

parameter N = 4;
parameter W = 12;

reg [W-1:0] comparadores [N];
reg [W-1:0] registros [N];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        for (int i = 0; i < N; i = i + 1) begin
            comparadores[i] <= 0;
            registros[i] <= 0;
        end
        sal_val <= 0;
        sal <= 0;
    end else if (ent_val) begin
        for (int i = 0; i < N-1; i = i + 1) begin
            if (comparadores[i] > comparadores[i+1]) begin
                registros[i] <= comparadores[i];
                comparadores[i] <= comparadores[i+1];
                comparadores[i+1] <= registros[i];
            end else begin
                comparadores[i] <= comparadores[i];
                comparadores[i+1] <= comparadores[i+1];
            end
        end
        sal_val <= 1;
        sal <= {comparadores[0], comparadores[1], comparadores[2], comparadores[3]};
    end else begin
        sal_val <= 0;
        sal <= 0;
    end
end

endmodule
