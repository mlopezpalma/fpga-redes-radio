module divisor #(parameter M = 13500000, parameter B = $clog2(M)) (input clk, input rst, output reg led);
    reg [B-1:0] counter;
    
    always @(posedge clk or posedge rst) begin
        if (rst)
            counter <= 0;
        else
            counter <= counter + 1;
        
        if (counter == M - 1)
            led <= ~led;
        
        if (counter == M - 1)
            counter <= 0;
    end
endmodule
