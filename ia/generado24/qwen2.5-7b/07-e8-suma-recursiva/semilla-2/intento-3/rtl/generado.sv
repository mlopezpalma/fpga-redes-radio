module suma_recursiva #(parameter int W=12, parameter int N=8) (
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [W-1:0] x,
    output reg [W+$clog2(N)-1:0] y,
    output reg sal_val
);
    reg [W+$clog2(N)-1:0] y_anterior;
    reg [W-1:0] buffer[N-1:0];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            sal_val <= 0;
            y_anterior <= 0;
            for (int i = 0; i < N; i = i + 1) begin
                buffer[i] <= 0;
            end
        end else if (ent_val) begin
            // Actualizar el buffer con la nueva muestra x
            for (genvar i = 0; i < N-1; i = i + 1) begin : update_buffer
                buffer[i+1] <= buffer[i];
            end
            
            buffer[0] <= x;
            
            // Calcular y_anterior + x - x[n-N]
            reg [W+$clog2(N)-1:0] temp_y;
            temp_y = {y_anterior, 1'b0} - {buffer[0], 1'b0} + {buffer[N-1], 1'b0};
            y <= temp_y[W+$clog2(N)-1:0];
            
            // Actualizar y_anterior
            y_anterior <= y;
            
            // Emitir la salida
            sal_val <= 1;
        end else begin
            sal_val <= 0;
        end
    end
endmodule
