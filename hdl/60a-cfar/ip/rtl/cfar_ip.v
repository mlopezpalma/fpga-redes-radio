// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 60a-cfar: la IP «Detector de ocupación CA-CFAR» sin bus: registros, flujos e interrupción alrededor del
// núcleo cfar. Los envoltorios cfar_axi, cfar_avalon y cfar_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module cfar_ip #(
    parameter TQ = 87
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
    input  wire          s_esp_valid,
    output wire          s_esp_ready,
    input  wire [47:0]   s_esp_data,
    output wire          m_det_valid,
    input  wire          m_det_ready,
    output wire [7:0]    m_det_data,
    output wire          m_ocu_valid,
    input  wire          m_ocu_ready,
    output wire [15:0]   m_ocu_data,
    output wire          irq
);
    localparam N = 128;
    localparam WP = 35;
    localparam H = 4;
    localparam G = 2;
    localparam FT = 8;
    localparam WT = 12;
    localparam KMIN = 1;
    localparam KMAX = 63;
    localparam CB = 4;
    localparam C = 15;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire [6:0] n_ent_k;
    wire [34:0] n_ent_pot;
    wire n_det_val;
    wire [6:0] n_det_k;
    wire n_det;
    wire n_ocu_val;
    wire [14:0] n_ocu_mask;
    wire n_ocupado;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h60A00100;
    localparam [11:0] c_forma_tq = TQ;
    localparam [3:0] c_forma_ft = FT;
    localparam [7:0] c_forma_c = C;
    reg  c_ctrl_irq_en;
    reg  c_estado_mascara;
    reg  c_estado_desb_det;
    reg  c_estado_desb_ocu;
    wire c_estado_ocupado;
    wire rst_nucleo = rst;
    wire [6:0] f_det_ocupacion;
    wire f_det_desborde;
    wire [2:0] f_ocu_ocupacion;
    wire f_ocu_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_mascara = n_ocu_val;
    wire ps_c_estado_desb_det = f_det_desborde;
    wire ps_c_estado_desb_ocu = f_ocu_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_mascara <= 1'd0;
            c_estado_desb_det <= 1'd0;
            c_estado_desb_ocu <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd2: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_mascara <= (c_estado_mascara & ~((wr_en && wr_idx == 2'd3) ? wm[0] : 1'd0)) | ps_c_estado_mascara;
            c_estado_desb_det <= (c_estado_desb_det & ~((wr_en && wr_idx == 2'd3) ? wm[1] : 1'd0)) | ps_c_estado_desb_det;
            c_estado_desb_ocu <= (c_estado_desb_ocu & ~((wr_en && wr_idx == 2'd3) ? wm[2] : 1'd0)) | ps_c_estado_desb_ocu;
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
            2'd1: rd_data = {8'd0, c_forma_c, c_forma_ft, c_forma_tq};   // FORMA
            2'd2: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            2'd3: rd_data = {28'd0, c_estado_ocupado, c_estado_desb_ocu, c_estado_desb_det, c_estado_mascara};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupado = n_ocupado;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada esp
    assign s_esp_ready = (~n_ocupado);
    assign n_ent_val = s_esp_valid & s_esp_ready;
    assign n_ent_pot = s_esp_data[34:0];
    assign n_ent_k = s_esp_data[41:35];
    // ---- flujo de salida det
    wire [7:0] e_det = {n_det_k, n_det};
    wire [7:0] d_det = e_det;
    wire [7:0] f_det_din = {d_det};
    wire [7:0] f_det_dout;
    wire f_det_llena, f_det_vacia;
    assign f_det_desborde = n_det_val & f_det_llena;
    cfar_fifo #(.W(8), .AW(6)) fifo_det (
        .clk(clk), .rst(rst_nucleo), .push(n_det_val), .din(f_det_din), .full(f_det_llena),
        .pop(m_det_ready), .dout(f_det_dout), .empty(f_det_vacia), .count(f_det_ocupacion));
    assign m_det_valid = ~f_det_vacia;
    assign m_det_data = f_det_dout[7:0];
    // ---- flujo de salida ocu
    wire [14:0] e_ocu = n_ocu_mask;
    wire [15:0] d_ocu = e_ocu;
    wire [15:0] f_ocu_din = {d_ocu};
    wire [15:0] f_ocu_dout;
    wire f_ocu_llena, f_ocu_vacia;
    assign f_ocu_desborde = n_ocu_val & f_ocu_llena;
    cfar_fifo #(.W(16), .AW(2)) fifo_ocu (
        .clk(clk), .rst(rst_nucleo), .push(n_ocu_val), .din(f_ocu_din), .full(f_ocu_llena),
        .pop(m_ocu_ready), .dout(f_ocu_dout), .empty(f_ocu_vacia), .count(f_ocu_ocupacion));
    assign m_ocu_valid = ~f_ocu_vacia;
    assign m_ocu_data = f_ocu_dout[15:0];
    assign irq = (c_estado_mascara & c_ctrl_irq_en) | (c_estado_desb_det & c_ctrl_irq_en) | (c_estado_desb_ocu & c_ctrl_irq_en);

    cfar #(.N(N), .WP(WP), .H(H), .G(G), .FT(FT), .WT(WT), .TQ(TQ), .KMIN(KMIN), .KMAX(KMAX), .CB(CB), .C(C)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent_k(n_ent_k),
        .ent_pot(n_ent_pot),
        .det_val(n_det_val),
        .det_k(n_det_k),
        .det(n_det),
        .ocu_val(n_ocu_val),
        .ocu_mask(n_ocu_mask),
        .ocupado(n_ocupado)
    );
endmodule
