module tiempo_muerto #(
    parameter D=50, 
    parameter CW=6
) (
    input wire clk,
    input wire rst,
    input wire pwm,
    output reg alto,
    output reg bajo
);
    localparam T = 2**CW;
    reg [CW-1:0] counter;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            alto <= 0;
            bajo <= 0;
            counter <= 0;
        end else begin
            if (pwm) begin
                if (counter == D-1) begin
                    alto <= 1;
                    bajo <= 0;
                    counter <= 0;
                end else if (counter < D-1) begin
                    alto <= 0;
                    bajo <= 0;
                    counter <= counter + 1;
                end
            end else begin
                if (counter == D-1) begin
                    alto <= 0;
                    bajo <= 1;
                    counter <= 0;
                end else if (counter < D-1) begin
                    alto <= 0;
                    bajo <= 0;
                    counter <= counter + 1;
                end
            end
        end
    end
endmodule
