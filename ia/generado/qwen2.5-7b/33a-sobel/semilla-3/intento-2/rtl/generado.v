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

reg [2:0] fila;
reg [6:0] columna;
reg [3:0] r, c;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        fila <= 2'b00;
        columna <= 7'd0;
        dentro <= 1'b0;
        val_s <= 1'b0;
        sof_s <= 1'b0;
    end else begin
        if (val_e == 1'b0) begin
            fila <= 2'b00;
            columna <= 7'd0;
            dentro <= 1'b0;
        end else begin
            if (sof_e) begin
                fila <= 2'b00;
                columna <= 7'd0;
                dentro <= 1'b0;
                val_s <= 1'b0;
                sof_s <= 1'b0;
            end else begin
                if (fila < 2 && columna < ANCHO - 2) begin
                    within_window <= 1'b0;
                    fila <= fila + 1'b1;
                    columna <= columna + 1'd1;
                    val_s <= 1'b1;
                    sof_s <= 0;
                end else if (fila == 2 && columna >= 2) begin
                    within_window <= 1'b1;
                    dentro <= 1'b1;
                    ventana[9*BPP +: BPP] <= pix_e; // w[3r+c] en [(3r+c)*BPP +: BPP]
                    ventana[(8*BPP + 3*r + c)*BPP +: BPP] <= pix_e; // Similar para otros píxeles
                    val_s <= 1'b1;
                    sof_s <= 0;
                end else begin
                    within_window <= 1'b0;
                    dentro <= 1'b0;
                    val_s <= 1'b0;
                    sof_s <= 0;
                end
            end
        end
    end
end

endmodule
