module barrido #(
    parameter N_LED = 6,
    parameter DIV  = 4,
    parameter M    = 3
) (
    input wire clk, rst,
    input wire btn,
    output reg [N_LED-1:0] led,
    output reg pausa
);
    // Internal signals
    reg s1, s2;
    reg cr, estable;
    reg [M-1:0] cuenta, tick;
    reg previo;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            s1 <= 0;
            s2 <= 0;
            cr <= 0;
            estable <= 0;
            cuenta <= 0;
            tick <= 0;
            led <= 2'b01;
            pausa <= 0;
            previo <= 0;
        end else begin
            // Synchronizer and debouncing
            s1 <= btn;
            if (s2 == estable) begin
                cr <= 0;
            end else if (cr == (1 << M) - 1) begin
                estable <= s2;
                cr <= 0;
            end else begin
                cr <= cr + 1;
            end

            // Debouncing output
            previo <= estable;
            if (estable && !previo) begin
                pausa <= ~pausa;
            end

            // Divider
            if (cuenta == DIV - 1) begin
                cuenta <= 0;
                tick <= 1;
            end else begin
                cuenta <= cuenta + 1;
                tick <= 0;
            end

            // LED counter and direction control
            if (tick && !pausa) begin
                reg [N_LED-1:0] temp_led;
                temp_led = led;
                if (!dir && (temp_led >> (N_LED - 1)) & 1) begin
                    dir <= 1;
                    led <= temp_led >> 1;
                end else if (dir && (led & 1)) begin
                    dir <= 0;
                    led <= temp_led << 1;
                end else if (!dir) begin
                    led <= (temp_led << 1) & ((1 << N_LED) - 1);
                end else begin
                    led <= temp_led >> 1;
                end
            end
        end
    end

    // Direction control logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            dir <= 0;
        end else if (!pausa && tick) begin
            reg [N_LED-1:0] temp_led;
            temp_led = led;
            if (!dir && (temp_led >> (N_LED - 1)) & 1) begin
                dir <= 1;
                led <= temp_led >> 1;
            end else if (dir && (led & 1)) begin
                dir <= 0;
                led <= temp_led << 1;
            end else if (!dir) begin
                led <= (temp_led << 1) & ((1 << N_LED) - 1);
            end else begin
                led <= temp_led >> 1;
            end
        end
    end

endmodule
