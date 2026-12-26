module barrido_sentido #(parameter N_LED = 6, DIV = 4, M = 3) (
    input clk,
    input rst,
    input boton,
    output reg [N_LED-1:0] led,
    output wire dir
);

reg [M-1:0] cr;
reg previo, pulso;
reg [DIV-1:0] cuenta;

reg s1_out, s2_out;  // señales de salida para sincronizar los cambios

wire s1, s2;
always @(posedge clk) begin
    s1 <= boton;
    s2 <= s1;
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        cr <= 0;
        previo <= 0;
        pulso <= 0;
        cuenta <= 0;
        led <= 1 << N_LED-1;
        dir <= 0;
    end else begin
        // sincronizador y antirrebote
        if (s2_out == previo) cr <= 0;
        else if (cr == (1 << M) - 1) begin
            previo <= s2_out;
            cr <= 0;
        end else cr <= cr + 1;
        
        pulso <= (previo && ~previo);
        
        // divisor
        if (cuenta == DIV-1) begin
            cuenta <= 0;
            led <= 1 << N_LED-1;
        end
        
        // barrido
        if (pulso) dir <= ~dir ^ 1;
        else if (cuenta == 0) begin
            alto <= (led >> (N_LED-1)) & 1;
            if (!dir && alto)
                led <= (led >> 1);
            else if (dir && (led & 1))
                led <= (led << 1);
            else if (!dir)
                led <= (led << 1) & ((1 << N_LED)-1);
            else
                led <= (led >> 1);
        end
    end
end

reg [N_LED-1:0] alto;
always @(posedge clk or posedge rst) begin
    if (rst) alto <= 0;
    else if (!dir && (led >> (N_LED-1)) & 1)
        alto <= led >> 1;
    else if (dir && (led & 1))
        alto <= (led << 1);
end

always @(posedge clk or posedge rst) begin
    s1_out <= s1;
    s2_out <= s2;
end

endmodule
