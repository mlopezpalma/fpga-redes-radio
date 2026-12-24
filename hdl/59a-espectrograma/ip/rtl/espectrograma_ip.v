// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 59a-espectrograma: la IP «Espectrograma mel logarítmico» sin bus: registros, flujos e interrupción alrededor del
// núcleo espectrograma. Los envoltorios espectrograma_axi, espectrograma_avalon y espectrograma_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module espectrograma_ip (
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [15:0]   s_x_data,
    output wire          m_l_valid,
    input  wire          m_l_ready,
    output wire [7:0]    m_l_data,
    output wire          m_l_user,
    output wire          irq
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire [15:0] n_ent_x;
    wire n_sal_val;
    wire n_sal_ini;
    wire [3:0] n_sal_b;
    wire [7:0] n_sal_l;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h59A00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_trama;
    reg  c_estado_desb;
    wire [5:0] c_ocupacion_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [5:0] f_l_ocupacion;
    wire f_l_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_trama = n_sal_ini;
    wire ps_c_estado_desb = f_l_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_trama <= 1'd0;
            c_estado_desb <= 1'd0;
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
            c_estado_trama <= (c_estado_trama & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_trama;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            2'd2: rd_data = {30'd0, c_estado_desb, c_estado_trama};   // ESTADO
            2'd3: rd_data = {26'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_ocupacion_valor = f_l_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = 1'b1;
    assign n_ent_val = s_x_valid & s_x_ready;
    assign n_ent_x = s_x_data[15:0];
    // ---- flujo de salida l
    wire [7:0] e_l = n_sal_l;
    wire [7:0] d_l = e_l;
    wire [8:0] f_l_din = {n_sal_ini, d_l};
    wire [8:0] f_l_dout;
    wire f_l_llena, f_l_vacia;
    assign f_l_desborde = n_sal_val & f_l_llena;
    espectrograma_fifo #(.W(9), .AW(5)) fifo_l (
        .clk(clk), .rst(rst_nucleo), .push(n_sal_val), .din(f_l_din), .full(f_l_llena),
        .pop(m_l_ready), .dout(f_l_dout), .empty(f_l_vacia), .count(f_l_ocupacion));
    assign m_l_valid = ~f_l_vacia;
    assign m_l_data = f_l_dout[7:0];
    assign m_l_user = f_l_dout[8];
    assign irq = (c_estado_trama & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    espectrograma nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent_x(n_ent_x),
        .sal_val(n_sal_val),
        .sal_ini(n_sal_ini),
        .sal_b(n_sal_b),
        .sal_l(n_sal_l)
    );
endmodule
