// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 57a-mlp-hls4ml: la IP «Red densa 64-16-10 de hls4ml» sin bus: registros, flujos e interrupción alrededor del
// núcleo mlp_hls4ml. Los envoltorios mlp_hls4ml_axi, mlp_hls4ml_avalon y mlp_hls4ml_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module mlp_hls4ml_ip (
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
    input  wire          s_x_valid,
    output wire          s_x_ready,
    input  wire [319:0]  s_x_data,
    output wire          m_z_valid,
    input  wire          m_z_ready,
    output wire [215:0]  m_z_data,
    output wire          irq
);
    localparam BZ = 21;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [319:0] n_x;
    wire n_x_valido;
    wire n_x_listo;
    wire [209:0] n_z;
    wire n_z_valido;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h57A00100;
    localparam [7:0] c_forma_bz = BZ;
    reg  c_ctrl_irq_en;
    reg  c_estado_res;
    reg  c_estado_desb;
    wire [2:0] c_ocupacion_valor;
    wire rst_nucleo = rst;
    wire [2:0] f_z_ocupacion;
    wire f_z_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_res = n_z_valido;
    wire ps_c_estado_desb = f_z_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_res <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd2: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_res <= (c_estado_res & ~((wr_en && wr_idx == 3'd3) ? wm[0] : 1'd0)) | ps_c_estado_res;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd3) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            3'd1: rd_data = {24'd0, c_forma_bz};   // FORMA
            3'd2: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            3'd3: rd_data = {30'd0, c_estado_desb, c_estado_res};   // ESTADO
            3'd4: rd_data = {29'd0, c_ocupacion_valor};   // OCUPACION
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_ocupacion_valor = f_z_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign n_x_valido = s_x_valid & credito_x;
    assign s_x_ready = n_x_listo & credito_x;
    assign n_x = s_x_data[319:0];
    // ---- flujo de salida z
    wire [209:0] e_z = n_z;
    wire [215:0] d_z = e_z;
    wire [215:0] f_z_din = {d_z};
    wire [215:0] f_z_dout;
    wire f_z_llena, f_z_vacia;
    assign f_z_desborde = n_z_valido & f_z_llena;
    mlp_hls4ml_fifo #(.W(216), .AW(2)) fifo_z (
        .clk(clk), .rst(rst_nucleo), .push(n_z_valido), .din(f_z_din), .full(f_z_llena),
        .pop(m_z_ready), .dout(f_z_dout), .empty(f_z_vacia), .count(f_z_ocupacion));
    assign m_z_valid = ~f_z_vacia;
    assign m_z_data = f_z_dout[215:0];
    // crédito: cada palabra aceptada en x saldrá por z; en camino + en el FIFO < 4
    reg  [3:0] vuelo_z;
    assign credito_x = ({1'b0, f_z_ocupacion} + vuelo_z) < 4'd4;
    always @(posedge clk)
        if (rst_nucleo) vuelo_z <= 4'd0;
        else vuelo_z <= vuelo_z + (s_x_valid & s_x_ready) - n_z_valido;
    assign irq = (c_estado_res & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    mlp_hls4ml #(.BZ(BZ)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .x(n_x),
        .x_valido(n_x_valido),
        .x_listo(n_x_listo),
        .z(n_z),
        .z_valido(n_z_valido)
    );
endmodule
