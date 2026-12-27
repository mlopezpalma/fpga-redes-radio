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
    import ventana3x3 from "ventana3x3.sv";

    reg [2*BPP-1:0] w;
    wire [9*BPP-1:0] ventana;
    wire dentro_ventana;

    ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana3x3_inst (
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

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            pix_s <= 0;
        end else begin
            if (val_e) begin
                w[2*BPP-1:0] <= {w[BPP-1:0], ventana[BPP-1:0]};
                w[BPP-1:BPP] <= ventana[2*BPP-1:3*BPP-2];
                w[BPP:BPP+1] <= ventana[3*BPP-2:BPP*4-4];
                w[BPP+1:2*BPP] <= ventana[BPP*4-4:BPP*5-8];

                if (modo == 0 || modo == 3) begin
                    pix_s <= umbral;
                end else if (modo == 1) begin
                    reg b [9];
                    for (integer i = 0; i < 9; i = i + 1) begin
                        b[i] <= ventana[i*BPP +: BPP] > umbral;
                    end
                    pix_s <= &b ? 2**BPP-1 : 0;
                end else if (modo == 2) begin
                    reg b [9];
                    for (integer i = 0; i < 9; i = i + 1) begin
                        b[i] <= ventana[i*BPP +: BPP] > umbral;
                    end
                    pix_s <= |b ? 2**BPP-1 : 0;
                end

                val_s <= 1;
                sof_s <= sof_e;
                dentro <= dentro_ventana & (w[2*BPP-1:BPP] == 0);
            end else begin
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                pix_s <= 0;
            end
        end
    end
endmodule
