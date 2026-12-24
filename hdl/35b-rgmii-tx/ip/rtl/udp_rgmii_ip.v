// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 35b-rgmii-tx: la IP «Emisor UDP por RGMII» sin bus: registros, flujos e interrupción alrededor del
// núcleo udp_rgmii. Los envoltorios udp_rgmii_axi, udp_rgmii_avalon y udp_rgmii_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module udp_rgmii_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [2:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [2:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    output wire          irq,
    output wire [3:0]    d_sub,
    output wire [3:0]    d_baj,
    output wire          ctl_sub,
    output wire          ctl_baj
);
    localparam LONG = 64;
    localparam AW = 6;
    localparam REG_RAM = 1;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_escribe;
    wire [5:0] n_dir;
    wire [7:0] n_dato;
    wire n_envia;
    wire n_ocupado;
    wire [3:0] n_d_sub;
    wire [3:0] n_d_baj;
    wire n_ctl_sub;
    wire n_ctl_baj;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h35B00100;
    reg  c_ctrl_envia;
    reg  c_ctrl_irq_en;
    wire c_estado_ocupado;
    reg  c_estado_fin;
    reg  [7:0] c_carga_dato;
    reg  [5:0] c_carga_dir;
    reg  c_carga_escribe;
    localparam [15:0] c_longitud_valor = LONG;
    wire rst_nucleo = rst;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    reg ant_c_estado_fin;
    always @(posedge clk) ant_c_estado_fin <= n_ocupado;
    wire ps_c_estado_fin = (ant_c_estado_fin & ~n_ocupado);

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_envia <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_fin <= 1'd0;
            c_carga_dato <= 8'd0;
            c_carga_dir <= 6'd0;
            c_carga_escribe <= 1'd0;
        end else begin
            c_ctrl_envia <= 1'd0;
            c_carga_escribe <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_envia <= wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    3'd3: begin   // CARGA
                        c_carga_dato <= (c_carga_dato & ~m[7:0]) | wm[7:0];
                        c_carga_dir <= (c_carga_dir & ~m[13:8]) | wm[13:8];
                        c_carga_escribe <= wm[16];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_fin <= (c_estado_fin & ~((wr_en && wr_idx == 3'd2) ? wm[1] : 1'd0)) | ps_c_estado_fin;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {30'd0, c_ctrl_irq_en, 1'd0};   // CTRL
            3'd2: rd_data = {30'd0, c_estado_fin, c_estado_ocupado};   // ESTADO
            3'd3: rd_data = {15'd0, 1'd0, 2'd0, c_carga_dir, c_carga_dato};   // CARGA
            3'd4: rd_data = {16'd0, c_longitud_valor};   // LONGITUD
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_envia = c_ctrl_envia;
    assign c_estado_ocupado = n_ocupado;
    assign n_dato = c_carga_dato;
    assign n_dir = c_carga_dir;
    assign n_escribe = c_carga_escribe;
    assign n_rst = rst_nucleo;
    assign irq = (c_estado_fin & c_ctrl_irq_en);
    assign d_sub = n_d_sub;
    assign d_baj = n_d_baj;
    assign ctl_sub = n_ctl_sub;
    assign ctl_baj = n_ctl_baj;

    udp_rgmii #(.LONG(LONG), .AW(AW), .REG_RAM(REG_RAM)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .escribe(n_escribe),
        .dir(n_dir),
        .dato(n_dato),
        .envia(n_envia),
        .ocupado(n_ocupado),
        .d_sub(n_d_sub),
        .d_baj(n_d_baj),
        .ctl_sub(n_ctl_sub),
        .ctl_baj(n_ctl_baj)
    );
endmodule
