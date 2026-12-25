module corrector (
    input clk, rst,
    input [111:0] msg,
    input [11:0] largo,
    input [23:0] sindrome,
    output reg [111:0] msg_c,
    output reg ok,
    output reg corregido,
    output reg val_c
);
    localparam LARGO = 1;
    localparam G = 32'h1FFF409;
    localparam int L = (LARGO == 1) ? 56 : 112;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            msg_c <= '{112{1\'b0}};
            ok <= 1'b0;
            corregido <= 1'b0;
            val_c <= 1'b0;
        end else begin
            // Cálculo de la tabla de síndromes
            reg [23:0] tabla[111:0];
            for (int k = 0; k < L; k = k + 1) begin
                reg [23:0] r = 0;
                for (int j = 0; j < 112; j = j + 1) begin
                    if (j == k) begin
                        r = r << 1 | 1;
                    end else begin
                        r = r << 1;
                    end
                    if (r[23]) begin
                        r = r ^ G;
                    end
                end
                tabla[k] <= r;
            end
            
            // Cálculo del síndrome y corrección
            reg [23:0] mascara = 0;
            for (int p = 0; p < L; p = p + 1) begin
                if ((LARGO == 1 && p >= 56) || (LARGO == 0 && p < 56)) begin
                    continue;
                end
                if (tabla[p] == sindrome) begin
                    mascara |= 1 << (111 - p);
                end
            end
            
            msg_c <= msg ^ mascara;
            ok <= (sindrome == 0 || mascara != 0);
            corregido <= (mascara != 0);
            val_c <= ok & corregido;
        end
    end
endmodule
