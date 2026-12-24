module media_exp #(parameter W=16, parameter K=4, parameter G=4) (
    input wire clk,
    input wire rst,
    input wire x_val,
    input wire signed [W-1:0] x,
    output reg signed [W-1:0] y,
    output reg y_val
);
    reg signed [W+G-1:0] acc;
    
    always @(posedge clk) begin
        if (rst) begin
            acc <= 0;
            y_val <= 0;
        end else if (x_val) begin
            acc <= acc + ((x << G) - acc) >> K;
        end
        // Aseguramos que y_val se retrasa dos flancos
        y_val <= x_val;
    end

    always @(posedge clk) begin
        if (!rst && !y_val) begin
            y <= 0;
        end else begin
            y <= (acc + (1 << (G-1))) >> G;
        end
    end
endmodule
