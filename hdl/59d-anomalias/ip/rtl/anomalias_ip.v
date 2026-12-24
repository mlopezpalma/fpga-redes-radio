// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 59d-anomalias: la IP «Detector de anomalías de un robot» sin bus: registros, flujos e interrupción alrededor del
// núcleo anomalias. Los envoltorios anomalias_axi, anomalias_avalon y anomalias_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module anomalias_ip (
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
    input  wire          s_imu_valid,
    output wire          s_imu_ready,
    input  wire [47:0]   s_imu_data,
    output wire          m_res_valid,
    input  wire          m_res_ready,
    output wire [47:0]   m_res_data,
    output wire          m_cls_valid,
    input  wire          m_cls_ready,
    output wire [31:0]   m_cls_data,
    output wire          irq
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_w;
    wire [31:0] n_z;
    wire n_r_val;
    wire [15:0] n_r;
    wire [31:0] n_theta;
    wire n_val_sal;
    wire [1:0] n_clase;
    wire [23:0] n_punt;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h59D00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_trama;
    reg  c_estado_desb_res;
    reg  c_estado_desb_cls;
    wire rst_nucleo = rst;
    wire [4:0] f_res_ocupacion;
    wire f_res_desborde;
    wire [2:0] f_cls_ocupacion;
    wire f_cls_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_trama = n_val_sal;
    wire ps_c_estado_desb_res = f_res_desborde;
    wire ps_c_estado_desb_cls = f_cls_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_trama <= 1'd0;
            c_estado_desb_res <= 1'd0;
            c_estado_desb_cls <= 1'd0;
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
            c_estado_trama <= (c_estado_trama & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_trama;
            c_estado_desb_res <= (c_estado_desb_res & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb_res;
            c_estado_desb_cls <= (c_estado_desb_cls & ~((wr_en && wr_idx == 2'd2) ? wm[2] : 1'd0)) | ps_c_estado_desb_cls;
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
            2'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            2'd2: rd_data = {29'd0, c_estado_desb_cls, c_estado_desb_res, c_estado_trama};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada imu
    reg [6:0] espera_imu;
    wire libre_imu = (espera_imu == 7'd0);
    always @(posedge clk)
        if (rst_nucleo) espera_imu <= 7'd0;
        else if (s_imu_valid & s_imu_ready) espera_imu <= 7'd99;
        else if (!libre_imu) espera_imu <= espera_imu - 7'd1;
    assign s_imu_ready = libre_imu;
    assign n_val_ent = s_imu_valid & s_imu_ready;
    assign n_w = s_imu_data[15:0];
    assign n_z = s_imu_data[47:16];
    // ---- flujo de salida res
    wire [47:0] e_res = {n_theta, n_r};
    wire [47:0] d_res = e_res;
    wire [47:0] f_res_din = {d_res};
    wire [47:0] f_res_dout;
    wire f_res_llena, f_res_vacia;
    assign f_res_desborde = n_r_val & f_res_llena;
    anomalias_fifo #(.W(48), .AW(4)) fifo_res (
        .clk(clk), .rst(rst_nucleo), .push(n_r_val), .din(f_res_din), .full(f_res_llena),
        .pop(m_res_ready), .dout(f_res_dout), .empty(f_res_vacia), .count(f_res_ocupacion));
    assign m_res_valid = ~f_res_vacia;
    assign m_res_data = f_res_dout[47:0];
    // ---- flujo de salida cls
    wire [25:0] e_cls = {n_punt, n_clase};
    wire [31:0] d_cls = e_cls;
    wire [31:0] f_cls_din = {d_cls};
    wire [31:0] f_cls_dout;
    wire f_cls_llena, f_cls_vacia;
    assign f_cls_desborde = n_val_sal & f_cls_llena;
    anomalias_fifo #(.W(32), .AW(2)) fifo_cls (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_cls_din), .full(f_cls_llena),
        .pop(m_cls_ready), .dout(f_cls_dout), .empty(f_cls_vacia), .count(f_cls_ocupacion));
    assign m_cls_valid = ~f_cls_vacia;
    assign m_cls_data = f_cls_dout[31:0];
    assign irq = (c_estado_trama & c_ctrl_irq_en) | (c_estado_desb_res & c_ctrl_irq_en) | (c_estado_desb_cls & c_ctrl_irq_en);

    anomalias nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .w(n_w),
        .z(n_z),
        .r_val(n_r_val),
        .r(n_r),
        .theta(n_theta),
        .val_sal(n_val_sal),
        .clase(n_clase),
        .punt(n_punt)
    );
endmodule
