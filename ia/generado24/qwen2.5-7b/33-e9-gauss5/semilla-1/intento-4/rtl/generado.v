module gauss5 #(parameter ANCHO=160, parameter BPP=8) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [BPP-1:0] pix_s
);

localparam ANCHO_4 = (ANCHO + 3) / 4;
reg [2*ANCHO-1:0] mem [0:ANCHO-1];
reg [8*ANCHO-1:0] sumas_v [0:4];
reg [BPP-1:0] pix_ant [0:4];
integer y, x;

// Inicializar el vector G
initial begin
    integer i;
    for (i = 0; i < 5; i = i + 1) begin
        if (i == 0) $valuechange(G[0], 1);
        else if (i == 1) $valuechange(G[1], 4);
        else if (i == 2) $valuechange(G[2], 6);
        else if (i == 3) $valuechange(G[3], 4);
        else if (i == 4) $valuechange(G[4], 1);
    end
end

always @(posedge clk) begin
    if (rst) begin
        mem <= '{default: 0};
        val_s <= 0;
        sof_s <= 0;
        for (x = 0; x < 5; x = x + 1) pix_ant[x] <= 0;
    end else if (val_e) begin
        // Actualizar la memoria con los píxeles anteriores
        mem[ANCHO-1:0] <= {mem[ANCHO-2:0], pix_e};
        
        // Calcular las sumas verticales
        for (y = 4; y < ANCHO; y = y + 1) begin
            for (x = 0; x < 5; x = x + 1) begin
                sumas_v[x] <= sumas_v[x] + mem[y][BPP-1:0] * G[4-x];
            end
        end
        
        // Calcular la salida horizontal
        for (y = 4; y < ANCHO; y = y + 1) begin
            pix_s <= (sumas_v[0] + sumas_v[1] + sumas_v[2] + sumas_v[3] + sumas_v[4] + 
                      mem[y][BPP-1:0] * G[4] + pix_ant[0] * G[4] + pix_ant[1] * G[3] +
                      pix_ant[2] * G[2] + pix_ant[3] * G[1] + pix_ant[4] * G[0]) >> 8;
            pix_ant <= {mem[y-4][BPP-1:0], pix_ant[0], pix_ant[1], pix_ant[2], pix_ant[3]};
        end
        
        // Generar la salida
        val_s <= 1;
        sof_s <= sof_e & (y == ANCHO - 1);
    end else begin
        val_s <= 0;
        sof_s <= 0;
    end
end

endmodule
