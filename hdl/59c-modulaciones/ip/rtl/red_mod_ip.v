// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 59c-modulaciones: la IP «Red de modulaciones 28-32-16-7» sin bus: registros, flujos e interrupción alrededor del
// núcleo red_mod. Los envoltorios red_mod_axi, red_mod_avalon y red_mod_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module red_mod_ip (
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
    input  wire          s_rasgos_valid,
    output wire          s_rasgos_ready,
    input  wire [7:0]    s_rasgos_data,
    output wire          m_c_valid,
    input  wire          m_c_ready,
    output wire [15:0]   m_c_data,
    output wire          irq
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_ent_val;
    wire [7:0] n_ent_x;
    wire n_listo;
    wire n_val_sal;
    wire [2:0] n_clase;
    wire [7:0] n_punt;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h59C00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_res;
    reg  c_estado_desb;
    wire c_estado_listo;
    wire [2:0] c_ocupacion_valor;
    wire rst_nucleo = rst;
    wire [2:0] f_c_ocupacion;
    wire f_c_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_res = n_val_sal;
    wire ps_c_estado_desb = f_c_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_res <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_res <= (c_estado_res & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_res;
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
            2'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            2'd2: rd_data = {29'd0, c_estado_listo, c_estado_desb, c_estado_res};   // ESTADO
            2'd3: rd_data = {29'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_listo = n_listo;
    assign c_ocupacion_valor = f_c_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada rasgos
    assign s_rasgos_ready = (n_listo);
    assign n_ent_val = s_rasgos_valid & s_rasgos_ready;
    assign n_ent_x = s_rasgos_data[7:0];
    // ---- flujo de salida c
    wire [10:0] e_c = {n_punt, n_clase};
    wire [15:0] d_c = e_c;
    wire [15:0] f_c_din = {d_c};
    wire [15:0] f_c_dout;
    wire f_c_llena, f_c_vacia;
    assign f_c_desborde = n_val_sal & f_c_llena;
    red_mod_fifo #(.W(16), .AW(2)) fifo_c (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_c_din), .full(f_c_llena),
        .pop(m_c_ready), .dout(f_c_dout), .empty(f_c_vacia), .count(f_c_ocupacion));
    assign m_c_valid = ~f_c_vacia;
    assign m_c_data = f_c_dout[15:0];
    assign irq = (c_estado_res & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    red_mod nucleo (
        .clk(clk),
        .rst(n_rst),
        .ent_val(n_ent_val),
        .ent_x(n_ent_x),
        .listo(n_listo),
        .val_sal(n_val_sal),
        .clase(n_clase),
        .punt(n_punt)
    );
endmodule
