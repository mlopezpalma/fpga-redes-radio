module ventana3x3 #(parameter ANCHO=160, parameter BPP=8) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg dentro,
    output reg [9*BPP-1:0] ventana
);

parameter LAT_VENTANA = 2;
reg [ANCHO-1:0][2*BPP-1:0] mem; // Memoria para almacenar 2*BPP bits por palabra
reg [3:0] r, c;

always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        dentro <= 0;
        ventana <= 0;
        mem <= 0;
        r <= 0;
        c <= 0;
    end else if (val_e && !mem[r*ANCHO + c]) begin // Verifica si la posición está vacía
        mem[r*ANCHO + c] <= {2*BPP{pix_e}};
        r = 0;
        c = 0;
        val_s <= 1;
        sof_s <= sof_e;
        dentro <= 1;
        ventana <= {{BPP{1'b0}}, {BPP{1'b0}}, {BPP{1'b0}}}; // Inicializa ventana con ceros
    end else if (val_e) begin
        mem[r*ANCHO + c] <= {2*BPP{pix_e}};
        r = r + 1;
        c = 0;
        val_s <= 1;
        dentro <= 1;
        ventana <= {{mem[(r-1)*ANCHO + c+2][BPP-1:0]}, {mem[r*ANCHO + c+1][BPP-1:0]}, {mem[r*ANCHO + c+2][BPP-1:0]}};
    end else if (r > 0) begin
        r = r - 1;
        c = c + 1;
        val_s <= 1;
        dentro <= (r >= 2 && c >= 2);
        ventana <= {{mem[(r+1)*ANCHO + c-2][BPP-1:0]}, {mem[(r+1)*ANCHO + c-1][BPP-1:0]}, {mem[(r+1)*ANCHO + c][BPP-1:0]}};
    end else if (c > 0) begin
        c = 0;
        val_s <= 1;
        dentro <= 0;
        ventana <= 0;
    end else if (r == 0 && c == 0) begin
        val_s <= 0;
        sof_s <= 0;
        dentro <= 0;
        ventana <= 0;
    end else if (val_e) begin
        mem[r*ANCHO + c] <= {2*BPP{1'b0}};
        r = 0;
        c = 0;
    end
end

endmodule
