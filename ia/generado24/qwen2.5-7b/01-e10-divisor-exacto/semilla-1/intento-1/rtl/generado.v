module divisor #(
    parameter M = 13500000,
    parameter B = $clog2(M)
) (
    input wire clk,
    input wire rst,
    output reg led
);
    
    reg [B-1:0] counter;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter <= 0;
            led <= 0;
        end else begin
            if (counter == M-1) begin
                led <= ~led;
                counter <= 0;
            end else begin
                counter <= counter + 1;
            end
        end
    end
endmodule
