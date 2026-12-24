// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 40a-complementario: la IP «Filtro complementario de inclinación» sin bus: registros, flujos e interrupción alrededor del
// núcleo complementario. Los envoltorios complementario_axi, complementario_avalon y complementario_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module complementario_ip (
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
    input  wire          s_wz_valid,
    output wire          s_wz_ready,
    input  wire [47:0]   s_wz_data,
    output wire          m_theta_valid,
    input  wire          m_theta_ready,
    output wire [31:0]   m_theta_data
);
    localparam K = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_w;
    wire [15:0] n_b0;
    wire [31:0] n_z;
    wire n_val_sal;
    wire [31:0] n_theta;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h40A00100;
    reg  [15:0] c_b0_valor;
    wire [4:0] c_estado_ocupacion;
    reg  c_estado_desb;
    wire rst_nucleo = rst;
    wire [4:0] f_theta_ocupacion;
    wire f_theta_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_theta_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_b0_valor <= 16'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    2'd1: begin   // B0
                        c_b0_valor <= (c_b0_valor & ~m[15:0]) | wm[15:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[8] : 1'd0)) | ps_c_estado_desb;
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
            2'd1: rd_data = {16'd0, c_b0_valor};   // B0
            2'd2: rd_data = {23'd0, c_estado_desb, 3'd0, c_estado_ocupacion};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_b0 = c_b0_valor;
    assign c_estado_ocupacion = f_theta_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada wz
    assign s_wz_ready = credito_wz;
    assign n_val_ent = s_wz_valid & s_wz_ready;
    assign n_w = s_wz_data[15:0];
    assign n_z = s_wz_data[47:16];
    // ---- flujo de salida theta
    wire signed [31:0] e_theta = n_theta;
    wire [31:0] d_theta = $signed(e_theta);
    wire [31:0] f_theta_din = {d_theta};
    wire [31:0] f_theta_dout;
    wire f_theta_llena, f_theta_vacia;
    assign f_theta_desborde = n_val_sal & f_theta_llena;
    complementario_fifo #(.W(32), .AW(4)) fifo_theta (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_theta_din), .full(f_theta_llena),
        .pop(m_theta_ready), .dout(f_theta_dout), .empty(f_theta_vacia), .count(f_theta_ocupacion));
    assign m_theta_valid = ~f_theta_vacia;
    assign m_theta_data = f_theta_dout[31:0];
    // crédito: cada palabra aceptada en wz saldrá por theta; en camino + en el FIFO < 16
    reg  [5:0] vuelo_theta;
    assign credito_wz = ({1'b0, f_theta_ocupacion} + vuelo_theta) < 6'd16;
    always @(posedge clk)
        if (rst_nucleo) vuelo_theta <= 6'd0;
        else vuelo_theta <= vuelo_theta + (s_wz_valid & s_wz_ready) - n_val_sal;

    complementario #(.K(K)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .w(n_w),
        .b0(n_b0),
        .z(n_z),
        .val_sal(n_val_sal),
        .theta(n_theta)
    );
endmodule
