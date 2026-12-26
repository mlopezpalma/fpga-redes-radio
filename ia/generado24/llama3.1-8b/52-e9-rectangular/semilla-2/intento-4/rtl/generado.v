module systolic_rc #(parameter R = 2, C = 6, W = 8, ACC = 24) (
    input clk,
    input rst,
    input ent_val,
    input [R*W-1:0] a_col,
    input [(K-1)*W:0] b_fila,
    output reg sal_val,
    output [R*C*ACC-1:0] c
);
    parameter K = R + C - 1;
    reg signed [ACC-1:0] prod;

    always @ (posedge clk) begin
        if (rst) begin
            sal_val <= 'b0;
            c <= 'b0;
        end else if (ent_val) begin
            // obtener columnas de A y fila de B
            for (genvar i = 0; i < R; i++) begin
                prod <= a_col[(i*R+W-1)*W+: W] * b_fila[0+(K-1)*W:0];
                c[i*K*ACC+((K-1)*W): i*K*ACC+(K-1)*W] <= prod;
            end
            // realizar producto en cada PE
            sal_val <= 1'b1; // activar salida cuando se ha realizado el producto
        end else begin
            sal_val <= 'b0;
        end
    end

endmodule
