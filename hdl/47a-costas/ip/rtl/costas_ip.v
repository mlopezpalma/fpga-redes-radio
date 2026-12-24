// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 47a-costas: la IP «Lazo de Costas BPSK y QPSK» sin bus: registros, flujos e interrupción alrededor del
// núcleo costas. Los envoltorios costas_axi, costas_avalon y costas_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module costas_ip (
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
    input  wire [11:0]   ent_i,
    input  wire [11:0]   ent_q,
    output wire [12:0]   sal_i,
    output wire [12:0]   sal_q,
    output wire [13:0]   err
);
    localparam W = 12;
    localparam GP = 14;
    localparam GI = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_qpsk;
    wire [31:0] n_fcw0;
    wire [11:0] n_ent_i;
    wire [11:0] n_ent_q;
    wire [12:0] n_sal_i;
    wire [12:0] n_sal_q;
    wire [13:0] n_err;
    wire [31:0] n_frec;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h47A00100;
    reg  c_ctrl_en;
    reg  c_ctrl_qpsk;
    reg  [31:0] c_fcw0_valor;
    wire [31:0] c_frec_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_qpsk <= 1'd0;
            c_fcw0_valor <= 32'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                        c_ctrl_qpsk <= (c_ctrl_qpsk & ~m[1]) | wm[1];
                    end
                    2'd2: begin   // FCW0
                        c_fcw0_valor <= (c_fcw0_valor & ~m[31:0]) | wm[31:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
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
            2'd1: rd_data = {30'd0, c_ctrl_qpsk, c_ctrl_en};   // CTRL
            2'd2: rd_data = c_fcw0_valor;   // FCW0
            2'd3: rd_data = c_frec_valor;   // FREC
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_qpsk = c_ctrl_qpsk;
    assign n_fcw0 = c_fcw0_valor;
    assign c_frec_valor = n_frec;
    assign n_rst = rst_nucleo;
    assign n_ent_i = ent_i;
    assign n_ent_q = ent_q;
    assign sal_i = n_sal_i;
    assign sal_q = n_sal_q;
    assign err = n_err;

    costas #(.W(W), .GP(GP), .GI(GI)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .qpsk(n_qpsk),
        .fcw0(n_fcw0),
        .ent_i(n_ent_i),
        .ent_q(n_ent_q),
        .sal_i(n_sal_i),
        .sal_q(n_sal_q),
        .err(n_err),
        .frec(n_frec)
    );
endmodule
