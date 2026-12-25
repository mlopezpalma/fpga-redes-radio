module estereo_umbral #(
    parameter ANCHO=160,
    parameter D=16,
    localparam DW=$clog2(D),
    parameter UMBRAL=300
) (
    input wire clk, rst,
    input wire val_e, sof_e,
    input wire [7:0] izq_e, der_e,
    output reg val_s, sof_s,
    output reg fiable_s,
    output reg [DW-1:0] disp_s,
    output reg [11:0] sad_s
);

wire [ANCHO-1:0][31:0] sads;
reg [DW-1:0] min_disp;
reg [11:0] min_sad;

estereo_sad #(
    .ANCHO(ANCHO),
    .D(D)
) estereo (
    .clk(clk), .rst(rst),
    .val_e(val_e), .sof_e(sof_e),
    .izq_e(izq_e), .der_e(der_e),
    .disp(sads), .sad(sads)
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        fiable_s <= 0;
        disp_s <= 0;
        sad_s <= 0;
        min_disp <= DW-1;
        min_sad <= UMBRAL + 1;
    end else if (val_e) begin
        val_s <= 1;
        sof_s <= sof_e;
        for (int i = 0; i < ANCHO; i = i + 1) begin
            if (sads[i] < min_sad) begin
                min_disp <= disp_s[i];
                min_sad <= sads[i][DW-1:DW-DW];
            end
        end
        fiable_s <= (min_sad <= UMBRAL);
        disp_s <= min_disp;
        sad_s <= min_sad;
    end else if (!val_e && val_s) begin
        val_s <= 0;
    end
end

endmodule
