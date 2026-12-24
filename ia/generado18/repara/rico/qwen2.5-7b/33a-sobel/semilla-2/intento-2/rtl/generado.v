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
reg [ANCHO-1:0][2*BPP-1:0] mem; // Memoria para almacenar los píxeles
integer r, c;

always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        dentro <= 0;
        ventana <= 0;
        for (integer i = 0; i < ANCHO; i = i + 1) begin
            mem[i] <= {2*BPP{1'b0}};
        end
    end else if (val_e && !mem[ANCHO-1]) begin
        mem[ANCHO-1] <= {2*BPP{pix_e}};
        r = 0;
        c = 0;
        val_s <= 1;
        sof_s <= sof_e;
        dentro <= 1;
        ventana <= {mem[ANCHO-1], mem[ANCHO-1+1], mem[ANCHO-1+2]};
    end else if (val_e) begin
        mem[ANCHO-1 + c] <= {2*BPP{pix_e}};
        r = r + 1;
        c = 0;
        val_s <= 1;
        dentro <= 1;
        ventana <= {mem[ANCHO-1 + c], mem[ANCHO-1 + c + 1], mem[ANCHO-1 + c + 2]};
    end else if (r > 0) begin
        r = r - 1;
        c = c + 1;
        val_s <= 1;
        dentro <= (r >= 2 && c >= 2);
        ventana <= {mem[ANCHO-1 + c], mem[ANCHO-1 + c + 1], mem[ANCHO-1 + c + 2]};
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
        mem[ANCHO-1] <= {2*BPP{1'b0}};
        r = 0;
        c = 0;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        dentro <= 0;
        ventana <= 0;
    end else if (!mem[ANCHO-1] && val_e) begin // Ensure val_s is properly synchronized
        mem[ANCHO-1] <= {2*BPP{pix_e}};
        r = 0;
        c = 0;
        val_s <= 1;
        sof_s <= sof_e;
        dentro <= 1;
        ventana <= {mem[ANCHO-1], mem[ANCHO-1+1], mem[ANCHO-1+2]};
    end else if (val_e) begin
        mem[ANCHO-1 + c] <= {2*BPP{pix_e}};
        r = r + 1;
        c = 0;
        val_s <= 1;
        dentro <= 1;
        ventana <= {mem[ANCHO-1 + c], mem[ANCHO-1 + c + 1], mem[ANCHO-1 + c + 2]};
    end else if (r > 0) begin
        r = r - 1;
        c = c + 1;
        val_s <= 1;
        dentro <= (r >= 2 && c >= 2);
        ventana <= {mem[ANCHO-1 + c], mem[ANCHO-1 + c + 1], mem[ANCHO-1 + c + 2]};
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
        mem[ANCHO-1] <= {2*BPP{1'b0}};
        r = 0;
        c = 0;
    end
end

endmodule
