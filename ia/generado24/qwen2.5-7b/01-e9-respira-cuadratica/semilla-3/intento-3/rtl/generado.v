module respira_cuadratica #(parameter N=25, parameter W=8) (input clk, input rst, output reg led_respira);
    reg [N-1:0] cuenta;
    wire [W-1:0] brillo;

    always @(posedge clk or posedge rst) begin
        if (rst)
            cuenta <= 0;
        else
            caso: case (cuenta[N-1])
                1: begin
                    reg [N-2:0] b = ~({cuenta[N-2], cuenta[N-3:N-1-W]});
                    brillo <= (b * b) >> W;
                end
                default: begin
                    reg [W-1:0] b = ({cuenta[N-2], cuenta[N-3:N-1-W]});
                    brillo <= (b * b) >> W;
                end
            endcase
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            led_respira <= 0;
        else if (cuenta < brillo)
            led_respira <= 1;
        else
            led_respira <= 0;
    end
endmodule
