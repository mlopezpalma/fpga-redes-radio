module complementario_k (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [3:0] k,
    input wire signed [15:0] w,
    input wire signed [15:0] b0,
    input wire signed [31:0] z,
    output reg signed [31:0] theta
);

    localparam FS = 16;
    reg signed [47:0] th;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            th <= 0;
            theta <= 0;
        end else if (val_ent) begin
            reg signed [47:0] thp, e;
            // Calcular la parte entera de w - b0
            wire signed [15:0] diff = w - b0;
            thp = th + ((diff << FS));
            // Calcular la diferencia entre z y thp
            e = (z << FS) - thp;

            // Ajuste para redondeo
            reg signed [48:0] temp;
            temp = (thp + e) >> k;
            if ({temp[47], temp[46]} == 2'b01) begin
                temp += 1;
            end

            th <= temp[47:1];
            theta <= th >> FS;
        end
    end

endmodule
