module morfologia #(parameter ANCHO=160, parameter BPP=8) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    input wire [BPP-1:0] umbral,
    input wire [1:0] modo,
    output reg val_s,
    output reg sof_s,
    output reg dentro,
    output reg [BPP-1:0] pix_s
);
    localparam W = 9 * BPP;
    wire [W-1:0] ventana;
    wire dentro_ventana;

    ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana_inst (
        .clk(clk),
        .rst(rst),
        .val_e(val_e),
        .sof_e(sof_e),
        .pix_e(pix_e),
        .val_s(val_s),
        .sof_s(sof_s),
        .dentro(dentro_ventana),
        .ventana(ventana)
    );

    generate
        genvar i;
        wire [BPP-1:0] b[8];
        assign b[0] = ventana[0*BPP+:BPP] > umbral;
        assign b[1] = ventana[1*BPP+:BPP] > umbral;
        assign b[2] = ventana[2*BPP+:BPP] > umbral;
        assign b[3] = ventana[3*BPP+:BPP] > umbral;
        assign b[4] = ventana[4*BPP+:BPP] > umbral;
        assign b[5] = ventana[5*BPP+:BPP] > umbral;
        assign b[6] = ventana[6*BPP+:BPP] > umbral;
        assign b[7] = ventana[7*BPP+:BPP] > umbral;

        always @(posedge clk) begin
            if (rst) begin
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                pix_s <= 0;
            end else if (val_e && !sof_e) begin
                case (modo)
                    2'b00: pix_s <= b[4] ? (1 << BPP) - 1 : 0; // umbral del centro
                    2'b01: pix_s <= &b ? (1 << BPP) - 1 : 0;    // erosión
                    2'b10: pix_s <= |b ? (1 << BPP) - 1 : 0;    // dilatación
                    default: pix_s <= b[4] ? (1 << BPP) - 1 : 0; // umbral del centro
                endcase
                val_s <= 1;
                sof_s <= 0;
            end else if (sof_e) begin
                val_s <= 0;
                sof_s <= 1;
                dentro <= dentro_ventana;
            end
        end
    endgenerate
endmodule
