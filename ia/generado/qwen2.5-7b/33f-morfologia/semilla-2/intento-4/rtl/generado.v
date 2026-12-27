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

    reg [8:0] b_index;
    wire [BPP-1:0] b[9];
    
    generate
        genvar i;
        for (i = 0; i < 9; i++) begin : gen_b
            assign b[i] = ventana[i*BPP+:BPP] > umbral;
        end
    endgenerate

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            pix_s <= 0;
        end else if (val_e && !sof_e) begin
            case (modo)
                2'b00: 
                    if (b[4])
                        pix_s <= (1 << BPP) - 1; // umbral del centro
                    else
                        pix_s <= 0;
                2'b01: 
                    if (&b)
                        pix_s <= (1 << BPP) - 1; // erosión
                    else
                        pix_s <= 0;
                2'b10: 
                    if (|b)
                        pix_s <= (1 << BPP) - 1; // dilatación
                    else
                        pix_s <= 0;
                default: 
                    if (b[4])
                        pix_s <= (1 << BPP) - 1; // umbral del centro
                    else
                        pix_s <= 0;
            endcase
            val_s <= 1;
            sof_s <= 0;
        end else if (sof_e) begin
            val_s <= 0;
            sof_s <= 1;
            dentro <= dentro_ventana;
        end
    end
endmodule
