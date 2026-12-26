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

reg [ANCHO-1:0] latencia_val;
reg [ANCHO-1:0] latencia_sof;
wire [ANCHO-1:0] val_e_reg = latencia_val ? izq_e : der_e;
wire [ANCHO-1:0] sof_e_reg = latencia_sof;

reg [15:0] disp;
reg sad_menor_umbrales[ANCHO-1:0];
assign fiable_s = sad_menor_umbrales[latencia_val];

estereo_sad #(41, 33) estereo_inst (
    .clk(clk),
    .rst(rst),
    .val(val_e_reg),
    .sof(sof_e_reg),
    .izq(izq_e),
    .der(der_e),
    .disp(disp),
    .sad(sad_s)
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        latencia_val <= 0;
        latencia_sof <= 0;
        val_s <= 0;
        sof_s <= 0;
        fiable_s <= 0;
        disp_s <= 0;
    end else begin
        latencia_val <= latencia_val + 1;
        latencia_sof <= latencia_sof + 1;

        if (latencia_val == ANCHO) begin
            val_s <= 1;
            sof_s <= sof_e_reg;
            for (int i = 0; i < ANCHO; i = i + 1) begin
                sad_menor_umbrales[i] <= sad_s <= UMBRAL;
            end
        end

        if (latencia_val == ANCHO - 1) begin
            disp_s <= disp;
            fiable_s <= |sad_menor_umbrales;
        end else if (latencia_val >= ANCHO) begin
            val_s <= 0;
        end
    end
end

endmodule
