module barrido #(parameter N_LED=6, parameter DIV=4, parameter M=3) (
    input wire clk,
    input wire rst,
    output reg [N_LED-1:0] led,
    output reg pausa
);

reg [M-1:0] cr;
reg [DIV-1:0] cuenta;
reg tick;
reg dir;
reg [N_LED-1:0] led_reg;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cr <= 0;
        cuenta <= 0;
        tick <= 0;
        dir <= 0;
        led_reg <= {N_LED{1'b1}};
    end else begin
        // Sincronizador y antirrebote
        reg [M-1:0] s1, s2;
        always @(posedge clk) begin
            s1 <= boton;
            if (cr == 'd0) cr <= s2;
            else if ((cr + 1) == 'd0) cr <= s2;
            else cr <= cr + 1;

            if (s2 && !estable) cr <= 'd0;
        end

        // Divisor
        if (cuenta == DIV-1) begin
            cuenta <= 0;
            tick <= 1;
        end else begin
            cuenta <= cuenta + 1;
            tick <= 0;
        end

        // Barrido
        if (tick && !pausa) begin
            if (dir) led_reg <= led_reg >> 1;
            else led_reg <= (led_reg << 1) & {N_LED{1'b1}};
        end

        // Salidas
        reg estable;
        always @(posedge clk) begin
            estable <= cr == 'd0;
        end
    end
end

always @(*) begin
    pausa = tick && !estable;
end

assign led = led_reg;

endmodule
