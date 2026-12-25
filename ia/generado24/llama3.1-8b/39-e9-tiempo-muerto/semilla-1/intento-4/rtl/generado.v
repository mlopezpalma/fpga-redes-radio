module tiempo_muerto #(parameter D=50, CW=6)
(
    input clk,
    input rst,
    input [38:0] pwm,
    output reg alto,
    output reg bajo
);

reg [CW-1:0] contador;
reg [38:0] pwm_ant;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        alto <= 0;
        bajo <= 0;
        contador <= 0;
        pwm_ant <= 39'b0000000000000000000000000000000000000000000000000000000000000000;
    end else begin
        if (pwm != pwm_ant[37:0]) begin
            contador <= 0;
        end else if (contador < D-1) begin
            contador <= contador + 1;
        end

        alto <= (pwm[38] == 1 && contador >= D);
        bajo <= ((~pwm[38]) & (contador >= D));

        pwm_ant <= pwm;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        contador <= 0;
    end else begin
        if (contador < D-1) begin
            contador <= contador + 1;
        end
    end
end

endmodule
