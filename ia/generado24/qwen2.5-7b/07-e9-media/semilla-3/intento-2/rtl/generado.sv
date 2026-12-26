module media_ventana #(parameter W=12, parameter N=8, parameter ARQ=2) (input clk, input rst, input ent_val, input signed [W-1:0] x, output reg sal_val, output signed [W-1:0] y);
    wire sum;
    
    // Instancia de suma_ventana
    suma_ventana #(.W(W), .N(N), .ARQ(ARQ)) u_suma (.clk(clk), .rst(rst), .ent_val(ent_val), .x(x), .y(sum));
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sal_val <= 0;
            y <= 0;
        end else if (ent_val) begin
            sal_val <= 1;
            // Desplazamiento aritmético de log2(N) bits y redondeo hacia abajo
            y <= sum + N/2;
            #1; // Esperar un ciclo para que la salida de y esté disponible
        end else begin
            sal_val <= 0;
        end
    end
endmodule
