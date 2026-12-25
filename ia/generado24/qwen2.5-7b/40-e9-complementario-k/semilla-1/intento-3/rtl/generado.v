module complementario_k #(parameter K_WIDTH = 4) (
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [K_WIDTH-1:0] k,
    input wire signed [15:0] w,
    input wire signed [15:0] b0,
    input wire signed [31:0] z,
    output reg signed [31:0] theta
);

    localparam FS = 16;
    reg signed [47:0] th;

    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            th <= 0;
        else if (val_ent) begin
            reg signed [31:0] thp, e;
            // Calcular la parte del desplazador
            thp = th + ((w - b0) << FS);
            // Calcular el error y aplicar redondeo
            e = z << FS - thp;
            // Ajustar el redondeo para evitar desbordamientos y asegurar precisión
            th <= thp + (((e + (1 << (k - 1))) >> k) + (1 << 47)) >> 48;
        end
    end

    assign theta = th >> FS;

endmodule
