module gauss #(parameter ANCHO = 160, BPP = 8) (
    input logic clk,
    input logic rst,
    input logic val_e,
    input logic sof_e,
    input wire [BPP-1:0] pix_e,
    output logic val_s,
    output logic sof_s,
    output reg [BPP-1:0] pix_s
);

reg [2*BPP-1:0] ventana3x3;
reg [2*BPP-1:0] ventana3x3_dos_ciclos;

always @(posedge clk)
begin
    if (rst)
        ventana3x3 <= 0;
    else
    begin
        if (val_e)
            ventana3x3 <= {pix_e, pix_e, pix_e, pix_e, pix_e, pix_e, pix_e, pix_e};
        if (sof_e)
            ventana3x3_dos_ciclos <= ventana3x3;
    end
end

ventana3x3 ventana3x3_mod (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(ventana3x3),
    .val_s(val_s),
    .sof_s(sof_s),
    .pix_s(pix_s)
);

always @(posedge clk)
begin
    if (rst)
        ventana3x3_dos_ciclos <= 0;
    else
        ventana3x3_dos_ciclos <= ventana3x3_dos_ciclos;
end

reg [4*BPP-1:0] suma;
always @(posedge clk)
begin
    if (rst)
        suma <= 0;
    else
    begin
        if (val_s)
        begin
            for (int i = 0; i < 9; i++)
                suma[BPP*i+BPP-1:BPP*i] += ventana3x3_dos_ciclos[2*BPP*i+2*BPP-1:2*BPP*i];
        end
    end
end

always @(posedge clk)
begin
    if (rst)
        pix_s <= 0;
    else
        if (val_s)
            pix_s = $signed(suma[BPP*4+BPP-1:BPP*4]) >> BPP;
end

endmodule

module ventana3x3 #(parameter ANCHO = 160, BPP = 8) (
    input logic clk,
    input logic rst,
    input logic val_e,
    input logic sof_e,
    input wire [BPP-1:0] pix_e,
    output logic val_s,
    output logic sof_s,
    output reg [BPP-1:0] pix_s
);

reg [2*BPP-1:0] ventana;

always @(posedge clk)
begin
    if (rst)
        ventana <= 0;
    else
    begin
        if (val_e)
            ventana <= {pix_e, pix_e, pix_e};
        if (sof_e)
            pix_s = ventana[BPP*2+BPP-1:BPP*2];
    end
end

always @(posedge clk)
begin
    if (rst)
        val_s <= 0;
    else
        val_s <= sof_e;
end

endmodule
