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

reg [4*BPP-1:0] suma;

always @(posedge clk)
begin
    if (rst)
        suma <= 0;
    else
    begin
        if (val_e)
            for (int i = 0; i < 9; i++)
                suma[2*BPP*i+2*BPP-1:2*BPP*i] += ventana3x3[2*BPP*i+2*BPP-1:2*BPP*i];
    end
end

always @(posedge clk)
begin
    if (rst)
        pix_s <= 0;
    else
        if (val_e)
            begin
                case({8'd4, 9'd000})
                    16'd4000: begin
                        pix_s = $signed(suma[BPP*8+BPP-1:BPP*8]) >> BPP;
                        val_s <= 1'b1;
                    end
                    default:
                        val_s <= 1'b0;
                endcase
            end
        else if (sof_e)
            begin
                case({2'd2, 9'd000})
                    10'd200: pix_s = ventana3x3_dos_ciclos[BPP*2+BPP-1:BPP*2];
                endcase
            end
end

endmodule
