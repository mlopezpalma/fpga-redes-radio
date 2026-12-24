// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 54a-motor-red: la IP «Motor de red densa programable» sin bus: registros, flujos e interrupción alrededor del
// núcleo motor. Los envoltorios motor_axi, motor_avalon y motor_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module motor_ip (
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
    input  wire          s_img_valid,
    output wire          s_img_ready,
    input  wire [63:0]   s_img_data,
    output wire          m_c_valid,
    input  wire          m_c_ready,
    output wire [39:0]   m_c_data,
    output wire          irq,
    output wire          mem_pide,
    output wire [19:0]   mem_dir,
    output wire [7:0]    mem_lon,
    input  wire          mem_acepta,
    input  wire          mem_val,
    input  wire [63:0]   mem_dato
);
    localparam P = 8;
    localparam LP = 3;
    localparam WA = 32;
    localparam AA = 8;
    localparam AB = 6;
    localparam AD = 3;
    localparam AF = 6;
    localparam T = 16;
    localparam AM = 20;
    localparam NZ = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_cfg_we;
    wire [11:0] n_cfg_dir;
    wire [31:0] n_cfg_dato;
    wire n_ent_val;
    wire [63:0] n_ent_dato;
    wire n_listo;
    wire n_val_sal;
    wire [3:0] n_clase;
    wire [31:0] n_punt;
    wire n_mem_pide;
    wire [19:0] n_mem_dir;
    wire [7:0] n_mem_lon;
    wire n_mem_acepta;
    wire n_mem_val;
    wire [63:0] n_mem_dato;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h54A00100;
    reg  [11:0] c_cfg_dir_valor;
    reg  [31:0] c_cfg_dato_valor;
    reg  c_ctrl_we;
    reg  c_ctrl_irq_en;
    reg  c_estado_res;
    reg  c_estado_desb;
    wire c_estado_listo;
    wire rst_nucleo = rst;
    wire [2:0] f_c_ocupacion;
    wire f_c_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_res = n_val_sal;
    wire ps_c_estado_desb = f_c_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_cfg_dir_valor <= 12'd0;
            c_cfg_dato_valor <= 32'd0;
            c_ctrl_we <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_res <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            c_ctrl_we <= 1'd0;
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CFG_DIR
                        c_cfg_dir_valor <= (c_cfg_dir_valor & ~m[11:0]) | wm[11:0];
                    end
                    3'd2: begin   // CFG_DATO
                        c_cfg_dato_valor <= (c_cfg_dato_valor & ~m[31:0]) | wm[31:0];
                    end
                    3'd3: begin   // CTRL
                        c_ctrl_we <= wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_res <= (c_estado_res & ~((wr_en && wr_idx == 3'd4) ? wm[0] : 1'd0)) | ps_c_estado_res;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd4) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            3'd1: rd_data = {20'd0, c_cfg_dir_valor};   // CFG_DIR
            3'd2: rd_data = c_cfg_dato_valor;   // CFG_DATO
            3'd3: rd_data = {30'd0, c_ctrl_irq_en, 1'd0};   // CTRL
            3'd4: rd_data = {29'd0, c_estado_listo, c_estado_desb, c_estado_res};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_cfg_dir = c_cfg_dir_valor;
    assign n_cfg_dato = c_cfg_dato_valor;
    assign n_cfg_we = c_ctrl_we;
    assign c_estado_listo = n_listo;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada img
    assign s_img_ready = (n_listo & ~n_cfg_we);
    assign n_ent_val = s_img_valid & s_img_ready;
    assign n_ent_dato = s_img_data[63:0];
    // ---- flujo de salida c
    wire [35:0] e_c = {n_punt, n_clase};
    wire [39:0] d_c = e_c;
    wire [39:0] f_c_din = {d_c};
    wire [39:0] f_c_dout;
    wire f_c_llena, f_c_vacia;
    assign f_c_desborde = n_val_sal & f_c_llena;
    motor_fifo #(.W(40), .AW(2)) fifo_c (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_c_din), .full(f_c_llena),
        .pop(m_c_ready), .dout(f_c_dout), .empty(f_c_vacia), .count(f_c_ocupacion));
    assign m_c_valid = ~f_c_vacia;
    assign m_c_data = f_c_dout[39:0];
    assign irq = (c_estado_res & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);
    assign mem_pide = n_mem_pide;
    assign mem_dir = n_mem_dir;
    assign mem_lon = n_mem_lon;
    assign n_mem_acepta = mem_acepta;
    assign n_mem_val = mem_val;
    assign n_mem_dato = mem_dato;

    motor #(.P(P), .LP(LP), .WA(WA), .AA(AA), .AB(AB), .AD(AD), .AF(AF), .T(T), .AM(AM), .NZ(NZ)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .cfg_we(n_cfg_we),
        .cfg_dir(n_cfg_dir),
        .cfg_dato(n_cfg_dato),
        .ent_val(n_ent_val),
        .ent_dato(n_ent_dato),
        .listo(n_listo),
        .val_sal(n_val_sal),
        .clase(n_clase),
        .punt(n_punt),
        .mem_pide(n_mem_pide),
        .mem_dir(n_mem_dir),
        .mem_lon(n_mem_lon),
        .mem_acepta(n_mem_acepta),
        .mem_val(n_mem_val),
        .mem_dato(n_mem_dato)
    );
endmodule
