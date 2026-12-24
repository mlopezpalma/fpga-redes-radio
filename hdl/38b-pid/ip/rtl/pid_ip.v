// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 38b-pid: la IP «PID en coma fija con antiwindup» sin bus: registros, flujos e interrupción alrededor del
// núcleo pid. Los envoltorios pid_axi, pid_avalon y pid_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module pid_ip (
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
    input  wire          s_med_valid,
    output wire          s_med_ready,
    input  wire [15:0]   s_med_data,
    output wire          m_u_valid,
    input  wire          m_u_ready,
    output wire [15:0]   m_u_data,
    output wire          m_u_user
);
    localparam W = 16;
    localparam C = 18;
    localparam F = 12;
    localparam FD = 2;
    localparam UMAX = 1000;
    localparam WA = 48;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_en;
    wire n_aw;
    wire [15:0] n_cons;
    wire [15:0] n_med;
    wire [17:0] n_kp;
    wire [17:0] n_ki;
    wire [17:0] n_kd;
    wire [15:0] n_u;
    wire n_sat;
    wire n_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h38B00100;
    reg  c_ctrl_aw;
    reg  [15:0] c_cons_valor;
    reg  [17:0] c_kp_valor;
    reg  [17:0] c_ki_valor;
    reg  [17:0] c_kd_valor;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [4:0] f_u_ocupacion;
    wire f_u_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_u_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_aw <= 1'd1;
            c_cons_valor <= 16'd0;
            c_kp_valor <= 18'd0;
            c_ki_valor <= 18'd0;
            c_kd_valor <= 18'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_aw <= (c_ctrl_aw & ~m[0]) | wm[0];
                    end
                    3'd2: begin   // CONS
                        c_cons_valor <= (c_cons_valor & ~m[15:0]) | wm[15:0];
                    end
                    3'd3: begin   // KP
                        c_kp_valor <= (c_kp_valor & ~m[17:0]) | wm[17:0];
                    end
                    3'd4: begin   // KI
                        c_ki_valor <= (c_ki_valor & ~m[17:0]) | wm[17:0];
                    end
                    3'd5: begin   // KD
                        c_kd_valor <= (c_kd_valor & ~m[17:0]) | wm[17:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd6) ? wm[8] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5, 3'd6: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {31'd0, c_ctrl_aw};   // CTRL
            3'd2: rd_data = {16'd0, c_cons_valor};   // CONS
            3'd3: rd_data = {14'd0, c_kp_valor};   // KP
            3'd4: rd_data = {14'd0, c_ki_valor};   // KI
            3'd5: rd_data = {14'd0, c_kd_valor};   // KD
            3'd6: rd_data = {23'd0, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_aw = c_ctrl_aw;
    assign n_cons = c_cons_valor;
    assign n_kp = c_kp_valor;
    assign n_ki = c_ki_valor;
    assign n_kd = c_kd_valor;
    assign c_estado_ocupacion = f_u_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada med
    reg [2:0] espera_med;
    wire libre_med = (espera_med == 3'd0);
    always @(posedge clk)
        if (rst_nucleo) espera_med <= 3'd0;
        else if (s_med_valid & s_med_ready) espera_med <= 3'd6;
        else if (!libre_med) espera_med <= espera_med - 3'd1;
    assign s_med_ready = credito_med & libre_med;
    assign n_en = s_med_valid & s_med_ready;
    assign n_med = s_med_data[15:0];
    // ---- flujo de salida u
    wire signed [15:0] e_u = n_u;
    wire [15:0] d_u = $signed(e_u);
    wire [16:0] f_u_din = {n_sat, d_u};
    wire [16:0] f_u_dout;
    wire f_u_llena, f_u_vacia;
    assign f_u_desborde = n_val & f_u_llena;
    pid_fifo #(.W(17), .AW(4)) fifo_u (
        .clk(clk), .rst(rst_nucleo), .push(n_val), .din(f_u_din), .full(f_u_llena),
        .pop(m_u_ready), .dout(f_u_dout), .empty(f_u_vacia), .count(f_u_ocupacion));
    assign m_u_valid = ~f_u_vacia;
    assign m_u_data = f_u_dout[15:0];
    assign m_u_user = f_u_dout[16];
    // crédito: cada palabra aceptada en med saldrá por u; en camino + en el FIFO < 16
    reg  [5:0] vuelo_u;
    assign credito_med = ({1'b0, f_u_ocupacion} + vuelo_u) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_u <= 6'd0;
        else vuelo_u <= vuelo_u + (s_med_valid & s_med_ready) - n_val;

    pid #(.W(W), .C(C), .F(F), .FD(FD), .UMAX(UMAX), .WA(WA)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .en(n_en),
        .aw(n_aw),
        .cons(n_cons),
        .med(n_med),
        .kp(n_kp),
        .ki(n_ki),
        .kd(n_kd),
        .u(n_u),
        .sat(n_sat),
        .val(n_val)
    );
endmodule
