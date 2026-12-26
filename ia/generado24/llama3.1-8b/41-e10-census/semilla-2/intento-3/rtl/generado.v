module estereo_census #(parameter ANCHO=160, D=16, DW=$clog2(D)) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [7:0] izq_e,
    input [7:0] der_e,
    output reg val_s,
    output reg sof_s,
    output reg dentro_s,
    output reg [DW-1:0] disp_s,
    output reg [3:0] coste_s
);

// Características de la ventana 3x3 con Sobel
localparam W = 3;

reg [(W*W)-1:0] izq_c, der_c;
reg [(W*W)-1:0] izq_n, der_n;

// Árbol de mínimos de 41a
reg [DW-1:0] d_min;

always @(posedge clk) begin
    if (rst) begin
        val_s <= 1'b0;
        sof_s <= 1'b0;
        dentro_s <= 1'b0;
        disp_s <= {DW{1'b0}};
        coste_s <= {4{1'b0}};
        izq_c <= {(W*W){1'b0}};
        der_c <= {(W*W){1'b0}};
    end else if (val_e) begin
        // Codificar códigos de la ventana 3x3 para cada píxel
        for (int i = 0; i < ANCHO; i++) begin
            for (int j = 0; j < D; j++) begin
                izq_n[j] <= ((izq_e[i+j] < izq_e[i]) ? 1'b1 : 1'b0);
                der_n[j] <= ((der_e[i+j] < der_e[i]) ? 1'b1 : 1'b0);
            end
        end

        // Comparar códigos de la ventana derecha con la izquierda
        for (int i = 0; i < ANCHO; i++) begin
            if (i >= D+1 && i < ANCHO-2) begin
                d_min <= $signed(der_c[i-D] ^ izq_n[D]);
                coste_s <= {d_min[DW-1:DW-4], 4'b0};
            end else begin
                d_min <= 0;
                coste_s <= {4{1'b0}};
            end

            // Actualizar códigos de la ventana derecha
            for (int j = 0; j < W*W; j++) begin
                der_c[j] <= izq_n[j];
            end
        end

        // Preparar salida
        val_s <= 1'b1;
        sof_s <= sof_e;

    end
end

always @(posedge clk) begin
    if (val_s) begin
        for (int i = 0; i < ANCHO; i++) begin
            disp_s[i] <= d_min[DW-1+i];
        end
    end
end

function logic [DW-1:0] within_range(input logic [DW-1:0] a, input logic [DW-1:0] b);
  for (int i = DW-1; i >= 0; i--) begin
    if ((a[i] != b[i]) || (a[i] == 1'b0 && b[i] == 1'b1)) return 'b0;
  end
  return a;
endfunction

endmodule
