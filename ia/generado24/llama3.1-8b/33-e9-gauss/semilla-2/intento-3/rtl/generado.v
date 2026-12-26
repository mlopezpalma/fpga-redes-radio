module gauss #(parameter ANCHO = 160, BPP = 8) (
    input  wire clk,
    input  wire rst,

    input  wire val_e,
    input  wire sof_e,
    input  [BPP-1:0] pix_e,

    output reg val_s,
    output reg sof_s,
    output reg [(BPP*9)-1:0] pix_s
);

reg [(2*BPP+3)-1:0] ventana;
reg [(BPP*9)-1:0] suma;

parameter PESOS = {1, 2, 1, 2, 4, 2, 1, 2, 1};

always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        pix_s <= 'b0;
        ventana <= 'b0;
    end else if (val_e && !sof_e) begin
        ventana[BPP*8+:BPP] <= pix_e;
        for (int i = BPP-1; i >= 0; i--) begin
            ventana[i] <= ventana[i+1];
        end
        sof_s <= 1; // indica que la ventana está llena
    end
end

always @(posedge clk) begin
    if (!rst && sof_s) begin
        suma <= 'b0;
        for (int i = 0; i < 9; i++) begin
            suma[i*BPP+:BPP] <= ventana[i*BPP+:BPP] * PESOS[i];
        end
        pix_s <= {suma[BPP*8+:BPP], suma[BPP*7+:BPP*2:BPP+1], 
                 suma[BPP*6+:BPP*3:BPP*2+BPP], 
                 suma[BPP*5+:BPP*4:BPP*3+BPP], 
                 suma[BPP*4+:BPP*5:BPP*4+BPP],
                 suma[BPP*3+:BPP*6:BPP*5+BPP], 
                 suma[BPP*2+:BPP*7:BPP*6+BPP], 
                 suma[BPP*1+:BPP*8:BPP*7+BPP], 
                 suma[0+:BPP*9:BPP*8+BPP]};
        val_s <= 1;
    end
end

always @(posedge clk) begin
    if (!rst && val_s && !sof_s) begin
        for (int i = 0; i < BPP; i++) begin
            pix_s[BPP*9-1+i] <= $signed(pix_s[BPP*9-1+i]) + 8;
        end
        for (int i = 0; i < BPP; i++) begin
            pix_s[BPP*9-1+i] <= $unsigned(pix_s[BPP*9-1+i] >> 4);
        end
    end
end

always @(posedge clk) begin
    if (!rst && val_s && sof_s) begin
        for (int i = ANCHO*BPP-1; i >= 0; i--) begin
            pix_s[i] <= 0;
        end
    end
end

endmodule
