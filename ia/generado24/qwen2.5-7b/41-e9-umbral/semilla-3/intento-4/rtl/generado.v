module estereo_umbral #(parameter ANCHO=160, parameter D=16, localparam DW=$clog2(D), parameter UMBRAL=300) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [7:0] izq_e,
    input wire [7:0] der_e,
    output reg val_s,
    output reg sof_s,
    output reg fiable_s,
    output reg [DW-1:0] disp_s,
    output reg [11:0] sad_s
);

reg [ANCHO-1:0] izq_reg, der_reg;
wire [11:0] sad;
wire [DW-1:0] disp;
wire fiable;

estereo_sad #(.D(D), .DW(DW)) estereo (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .izq(izq_reg[7:0]),
    .der(der_reg[7:0]),
    .sad(sad),
    .disp(disp)
);

assign fiable = (sad <= UMBRAL) ? 1 : 0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        fiable_s <= 0;
        disp_s <= 0;
        sad_s <= 0;
    end else begin
        if (val_e) begin
            izq_reg <= izq_e;
            der_reg <= der_e;
            val_s <= 1;
            sof_s <= sof_e;
            fiable_s <= fiable;
            disp_s <= disp;
            sad_s <= sad;
        end else begin
            val_s <= 0;
            sof_s <= 0;
            fiable_s <= 0;
            disp_s <= 0;
            sad_s <= 0;
        end
    end
end

endmodule
