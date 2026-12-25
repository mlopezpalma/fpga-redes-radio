module media_ventana #(parameter W=12, parameter N=8, parameter ARQ=2) (input clk, input rst, input ent_val, input signed [W-1:0] x, output reg sal_val, output signed [W-1:0] y);
    wire [N*W-1:0] suma;
    
    // Instancia de la suma_ventana
    suma_ventana #(.W(W), .N(N), .ARQ(ARQ)) u_suma (.clk(clk), .rst(rst), .ent_val(ent_val), .x(x), .suma(suma));
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sal_val <= 0;
            y <= 0;
        end else begin
            if (ent_val) begin
                sal_val <= 1;
                y <= suma + N/2;
                y <= y >> log2(N);
            end else begin
                sal_val <= 0;
                y <= 0;
            end
        end
    end
endmodule
