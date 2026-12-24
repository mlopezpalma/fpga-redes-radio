// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 05d-fsm-binaria: la IP «Detector de la secuencia 1011 (binario)» sin bus: registros, flujos e interrupción alrededor del
// núcleo detector. Los envoltorios detector_bin_axi, detector_bin_avalon y detector_bin_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module detector_bin_ip (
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
    input  wire          x,
    output wire          moore,
    output wire          mealy
);
    localparam ONEHOT = 0;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_x;
    wire n_moore;
    wire n_mealy;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h5D00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    localparam [0:0] c_forma_onehot = ONEHOT;
    reg  c_estado_visto;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_visto = n_moore;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_visto <= 1'd0;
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
            c_estado_visto <= (c_estado_visto & ~((wr_en && wr_idx == 2'd3) ? wm[0] : 1'd0)) | ps_c_estado_visto;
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
            2'd2: rd_data = {31'd0, c_forma_onehot};   // FORMA
            2'd3: rd_data = {31'd0, c_estado_visto};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_rst = rst_nucleo;
    assign irq = (c_estado_visto & c_ctrl_irq_en);
    assign n_x = x;
    assign moore = n_moore;
    assign mealy = n_mealy;

    detector #(.ONEHOT(ONEHOT)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .x(n_x),
        .moore(n_moore),
        .mealy(n_mealy)
    );
endmodule
