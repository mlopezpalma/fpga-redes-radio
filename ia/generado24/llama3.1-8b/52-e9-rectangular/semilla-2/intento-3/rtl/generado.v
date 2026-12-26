module systolic_rc #(parameter R = 2, C = 6, W = 8, ACC = 24) (
    input clk,
    input rst,
    input ent_val,
    input [R*W-1:0] a_col,
    input [C*W-1:0] b_fila,
    output reg sal_val,
    output [R*C*ACC-1:0] c
);
    parameter K = R + C - 1;

    reg signed [ACC-1:0] prod;
    wire [ACC-1:0] a, b;

    always @ (posedge clk) begin
        if (rst) begin
            sal_val <= 'b0;
            c <= 'b0;
        end else if (ent_val) begin
            // obtener columnas de A y fila de B
            for (genvar i = 0; i < R; i++) begin
                a[i*W+R-1: i*W] <= {a_col[(i*R+W-1)*W+: W]};
            end
            b[0+(K-1)*W:0] <= {b_fila[(C-1)*W+: W]};
            // realizar producto en cada PE
            prod <= 'b0;
            for (genvar j = 0; j < C; j++) begin
                if ((j == 0) && (ent_pri[K-1] != 0)) begin
                    prod <= a[0*W] * b[j*W];
                end else begin
                    prod <= prod + a[(K-1)*W] * b[j*W];
                end
            end
            for (genvar j = 1; j < C; j++) begin
                if ((j == K-1) && (ent_pri[C-2] != 0)) begin
                    c[(C-1)*ACC+j*ACC+(K-1)*W: (C-1)*ACC+j*ACC+((K-1)*W)] <= prod;
                end else begin
                    c[(C-1)*ACC+j*ACC+(K-1)*W: (C-1)*ACC+j*ACC+((K-1)*W)] <= prod + a[0*W] * b[j*W];
                end
            end
            sal_val <= 1'b1; // activar salida cuando se ha realizado el producto
        end else begin
            sal_val <= 'b0;
        end
    end

endmodule
