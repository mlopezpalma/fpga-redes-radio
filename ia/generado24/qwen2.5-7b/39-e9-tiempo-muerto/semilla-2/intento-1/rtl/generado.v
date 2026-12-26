module tiempo_muerto #(parameter D=50, parameter CW=6);
input wire clk, rst;
input wire pwm;
output reg alto = 0;
output reg bajo = 0;

reg [CW-1:0] counter = 0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        alto <= 0;
        bajo <= 0;
        counter <= 0;
    end else begin
        if (pwm && !bajo) begin
            alto <= 1;
            counter <= D;
        end else if (!pwm && !alto) begin
            bajo <= 1;
            counter <= D;
        end else if (counter > 0) begin
            counter <= counter - 1;
        end
    end
end

assign alto = (pwm & (counter == D));
assign bajo = ((!pwm) & (counter == D));

endmodule
