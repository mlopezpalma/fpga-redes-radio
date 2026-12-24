// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 32c-dvi-patron: la IP «Generador de patrón DVI» sin bus: registros, flujos e interrupción alrededor del
// núcleo dvi_patron. Los envoltorios dvi_patron_axi, dvi_patron_avalon y dvi_patron_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module dvi_patron_ip #(
    parameter H_ACT = 640,
    parameter H_FP = 16,
    parameter H_SYNC = 96,
    parameter H_BP = 48,
    parameter V_ACT = 480,
    parameter V_FP = 10,
    parameter V_SYNC = 2,
    parameter V_BP = 33,
    parameter H_POL = 0,
    parameter V_POL = 0
) (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [1:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [1:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    output wire [9:0]    tmds0,
    output wire [9:0]    tmds1,
    output wire [9:0]    tmds2
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [1:0] n_sel;
    wire [9:0] n_tmds0;
    wire [9:0] n_tmds1;
    wire [9:0] n_tmds2;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h32C00100;
    reg  c_ctrl_en;
    reg  [1:0] c_patron_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_patron_valor <= 2'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                    end
                    2'd2: begin   // PATRON
                        c_patron_valor <= (c_patron_valor & ~m[1:0]) | wm[1:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {31'd0, c_ctrl_en};   // CTRL
            2'd2: rd_data = {30'd0, c_patron_valor};   // PATRON
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_sel = c_patron_valor;
    assign n_rst = rst_nucleo;
    assign tmds0 = n_tmds0;
    assign tmds1 = n_tmds1;
    assign tmds2 = n_tmds2;

    dvi_patron #(.H_ACT(H_ACT), .H_FP(H_FP), .H_SYNC(H_SYNC), .H_BP(H_BP), .V_ACT(V_ACT), .V_FP(V_FP), .V_SYNC(V_SYNC), .V_BP(V_BP), .H_POL(H_POL), .V_POL(V_POL)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .sel(n_sel),
        .tmds0(n_tmds0),
        .tmds1(n_tmds1),
        .tmds2(n_tmds2)
    );
endmodule
