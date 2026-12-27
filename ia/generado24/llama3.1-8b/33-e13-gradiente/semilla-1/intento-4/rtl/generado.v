module gradiente #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [BPP-1:0] pix_s
);

reg [9*BPP-1:0] ventana;
reg dentro;

always @(posedge clk) begin
    if (rst) begin
        dentro <= 0;
        ventana <= 0;
    end else if (val_e) begin
        dentro <= (ventana >= ANCHO && ventana[ANCHO*BPP-1:BPP] == 0);
        for (int i = 0; i < 9; i++) begin
            reg [BPP-1:0] w;
            w = ventana[i*BPP+:BPP];
            if (i == 3) begin
                w <= pix_e;
            end else begin
                w <= w;
            end
        end
    end
end

always @(posedge clk) begin
    if (rst || !val_e) begin
        val_s <= 0;
        sof_s <= 0;
        pix_s <= 0;
    end else if (dentro) begin
        reg [BPP-1:0] max, min;
        for (int i = 0; i < 9; i++) begin
            reg [BPP-1:0] w;
            w = ventana[i*BPP+:BPP];
            if (i == 3) begin
                max <= w;
                min <= w;
            end else if (w > max) begin
                max <= w;
            end else if (w < min) begin
                min <= w;
            end
        end
        val_s <= 1;
        sof_s <= 0;
        pix_s <= max - min;
    end else begin
        val_s <= 0;
        sof_s <= 0;
        pix_s <= 0;
    end
end

always @(posedge clk) begin
    if (sof_e && !val_e) sof_s <= 1;
end

always @(*)
begin
    if (dentro == 1'b1) begin
        for (int i = 0; i < 9; i++) begin
            reg [BPP-1:0] w;
            w = ventana[i*BPP+:BPP];
            if (i == 3) begin
                w <= pix_e;
            end else begin
                w <= w;
            end
        end
    end
end

endmodule
