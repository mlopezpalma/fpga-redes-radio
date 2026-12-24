// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 39b-svpwm: la IP «Modulación vectorial SVPWM trifásica» sin bus: registros, flujos e interrupción alrededor del
// núcleo svpwm. Los envoltorios svpwm_axi, svpwm_avalon y svpwm_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module svpwm_ip (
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
    input  wire          s_v_valid,
    output wire          s_v_ready,
    input  wire [31:0]   s_v_data,
    output wire          m_c_valid,
    input  wire          m_c_ready,
    output wire [39:0]   m_c_data,
    output wire          irq,
    output wire          pwm_a,
    output wire          pwm_b,
    output wire          pwm_c,
    output wire [10:0]   portadora
);
    localparam W = 16;
    localparam B = 11;
    localparam C3 = 56756;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_valfa;
    wire [15:0] n_vbeta;
    wire n_val_sal;
    wire [11:0] n_ca;
    wire [11:0] n_cb;
    wire [11:0] n_cc;
    wire [10:0] n_portadora;
    wire n_pwm_a;
    wire n_pwm_b;
    wire n_pwm_c;
    wire n_pico;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h39B00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_pico;
    reg  c_estado_desb;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [4:0] f_c_ocupacion;
    wire f_c_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_pico = n_pico;
    wire ps_c_estado_desb = f_c_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_pico <= 1'd0;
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
            c_estado_pico <= (c_estado_pico & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_pico;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {30'd0, c_ctrl_irq_en, c_ctrl_en};   // CTRL
            2'd2: rd_data = {19'd0, c_estado_ocupacion, 6'd0, c_estado_desb, c_estado_pico};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_c_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada v
    assign s_v_ready = credito_v;
    assign n_val_ent = s_v_valid & s_v_ready;
    assign n_valfa = s_v_data[15:0];
    assign n_vbeta = s_v_data[31:16];
    // ---- flujo de salida c
    wire [35:0] e_c = {n_cc, n_cb, n_ca};
    wire [39:0] d_c = e_c;
    wire [39:0] f_c_din = {d_c};
    wire [39:0] f_c_dout;
    wire f_c_llena, f_c_vacia;
    assign f_c_desborde = n_val_sal & f_c_llena;
    svpwm_fifo #(.W(40), .AW(4)) fifo_c (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_c_din), .full(f_c_llena),
        .pop(m_c_ready), .dout(f_c_dout), .empty(f_c_vacia), .count(f_c_ocupacion));
    assign m_c_valid = ~f_c_vacia;
    assign m_c_data = f_c_dout[39:0];
    // crédito: cada palabra aceptada en v saldrá por c; en camino + en el FIFO < 16
    reg  [5:0] vuelo_c;
    assign credito_v = ({1'b0, f_c_ocupacion} + vuelo_c) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_c <= 6'd0;
        else vuelo_c <= vuelo_c + (s_v_valid & s_v_ready) - n_val_sal;
    assign irq = (c_estado_pico & c_ctrl_irq_en);
    assign pwm_a = n_pwm_a;
    assign pwm_b = n_pwm_b;
    assign pwm_c = n_pwm_c;
    assign portadora = n_portadora;

    svpwm #(.W(W), .B(B), .C3(C3)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .valfa(n_valfa),
        .vbeta(n_vbeta),
        .val_sal(n_val_sal),
        .ca(n_ca),
        .cb(n_cb),
        .cc(n_cc),
        .portadora(n_portadora),
        .pwm_a(n_pwm_a),
        .pwm_b(n_pwm_b),
        .pwm_c(n_pwm_c),
        .pico(n_pico)
    );
endmodule
