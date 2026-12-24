// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 39a-clarke-park: la IP «Transformadas de Clarke y Park con CORDIC» sin bus: registros, flujos e interrupción alrededor del
// núcleo clarke_park. Los envoltorios clarke_park_axi, clarke_park_avalon y clarke_park_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module clarke_park_ip (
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
    input  wire          s_iab_valid,
    output wire          s_iab_ready,
    input  wire [47:0]   s_iab_data,
    output wire          m_idq_valid,
    input  wire          m_idq_ready,
    output wire [39:0]   m_idq_data
);
    localparam W = 16;
    localparam ITER = 16;
    localparam G = 4;
    localparam CK = 39797;
    localparam CB = 22977;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_ia;
    wire [15:0] n_ib;
    wire [15:0] n_theta;
    wire n_val_sal;
    wire [17:0] n_id;
    wire [17:0] n_iq;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h39A00100;
    wire [5:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [5:0] f_idq_ocupacion;
    wire f_idq_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_idq_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd1) ? wm[8] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {23'd0, c_estado_desb, 2'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_idq_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada iab
    assign s_iab_ready = credito_iab;
    assign n_val_ent = s_iab_valid & s_iab_ready;
    assign n_ia = s_iab_data[15:0];
    assign n_ib = s_iab_data[31:16];
    assign n_theta = s_iab_data[47:32];
    // ---- flujo de salida idq
    wire [35:0] e_idq = {n_iq, n_id};
    wire [39:0] d_idq = e_idq;
    wire [39:0] f_idq_din = {d_idq};
    wire [39:0] f_idq_dout;
    wire f_idq_llena, f_idq_vacia;
    assign f_idq_desborde = n_val_sal & f_idq_llena;
    clarke_park_fifo #(.W(40), .AW(5)) fifo_idq (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_idq_din), .full(f_idq_llena),
        .pop(m_idq_ready), .dout(f_idq_dout), .empty(f_idq_vacia), .count(f_idq_ocupacion));
    assign m_idq_valid = ~f_idq_vacia;
    assign m_idq_data = f_idq_dout[39:0];
    // crédito: cada palabra aceptada en iab saldrá por idq; en camino + en el FIFO < 32
    reg  [6:0] vuelo_idq;
    assign credito_iab = ({1'b0, f_idq_ocupacion} + vuelo_idq) < 7'd32;
    always @(posedge clk)
        if (rst_nucleo) vuelo_idq <= 7'd0;
        else vuelo_idq <= vuelo_idq + (s_iab_valid & s_iab_ready) - n_val_sal;

    clarke_park #(.W(W), .ITER(ITER), .G(G), .CK(CK), .CB(CB)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .ia(n_ia),
        .ib(n_ib),
        .theta(n_theta),
        .val_sal(n_val_sal),
        .id(n_id),
        .iq(n_iq)
    );
endmodule
