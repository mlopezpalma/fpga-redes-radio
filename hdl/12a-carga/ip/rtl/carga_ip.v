// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 12a-carga: la IP «Carga de prueba con firma» sin bus: registros, flujos e interrupción alrededor del
// núcleo carga. Los envoltorios carga_axi, carga_avalon y carga_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module carga_ip #(
    parameter K = 16,
    parameter CICLOS = 65536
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
    output wire          irq,
    output wire          fin,
    output wire [15:0]   firma
);
    localparam W = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_firma;
    wire n_fin;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h12A00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_fin;
    wire c_estado_parada;
    wire [15:0] c_firma_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_fin = n_fin;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_fin <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_fin <= (c_estado_fin & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_fin;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2, 2'd3: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {30'd0, c_ctrl_irq_en, c_ctrl_en};   // CTRL
            2'd2: rd_data = {30'd0, c_estado_parada, c_estado_fin};   // ESTADO
            2'd3: rd_data = {16'd0, c_firma_valor};   // FIRMA
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_parada = n_fin;
    assign c_firma_valor = n_firma;
    assign n_rst = rst_nucleo;
    assign irq = (c_estado_fin & c_ctrl_irq_en);
    assign fin = n_fin;
    assign firma = n_firma;

    carga #(.K(K), .W(W), .CICLOS(CICLOS)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .firma(n_firma),
        .fin(n_fin)
    );
endmodule
