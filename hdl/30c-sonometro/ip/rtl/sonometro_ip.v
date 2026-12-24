// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 30c-sonometro: la IP «Sonómetro en dBFS» sin bus: registros, flujos e interrupción alrededor del
// núcleo sonometro. Los envoltorios sonometro_axi, sonometro_avalon y sonometro_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module sonometro_ip #(
    parameter K = 12
) (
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
    input  wire [15:0]   s_x_data,
    output wire          m_nivel_valid,
    input  wire          m_nivel_ready,
    output wire [15:0]   m_nivel_data,
    output wire          irq
);
    localparam W = 16;
    localparam T = 6;
    localparam F = 8;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [15:0] n_x;
    wire n_x_val;
    wire [15:0] n_nivel;
    wire n_nivel_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h30C00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_nuevo;
    reg  c_estado_desb;
    wire [15:0] c_nivel_valor;
    localparam [31:0] c_ventana_valor = 1 << K;
    wire rst_nucleo = rst;
    wire [2:0] f_nivel_ocupacion;
    wire f_nivel_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_nuevo = n_nivel_val;
    wire ps_c_estado_desb = f_nivel_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_nuevo <= 1'd0;
            c_estado_desb <= 1'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[0]) | wm[0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_nuevo <= (c_estado_nuevo & ~((wr_en && wr_idx == 3'd2) ? wm[0] : 1'd0)) | ps_c_estado_nuevo;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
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
            3'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            3'd2: rd_data = {30'd0, c_estado_desb, c_estado_nuevo};   // ESTADO
            3'd3: rd_data = {16'd0, c_nivel_valor};   // NIVEL
            3'd4: rd_data = c_ventana_valor;   // VENTANA
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    reg [15:0] cap_c_nivel_valor;
    always @(posedge clk)
        if (rst_nucleo) cap_c_nivel_valor <= 16'd0;
        else if (n_nivel_val) cap_c_nivel_valor <= n_nivel;
    assign c_nivel_valor = cap_c_nivel_valor;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = 1'b1;
    assign n_x_val = s_x_valid & s_x_ready;
    assign n_x = s_x_data[15:0];
    // ---- flujo de salida nivel
    wire signed [15:0] e_nivel = n_nivel;
    wire [15:0] d_nivel = $signed(e_nivel);
    wire [15:0] f_nivel_din = {d_nivel};
    wire [15:0] f_nivel_dout;
    wire f_nivel_llena, f_nivel_vacia;
    assign f_nivel_desborde = n_nivel_val & f_nivel_llena;
    sonometro_fifo #(.W(16), .AW(2)) fifo_nivel (
        .clk(clk), .rst(rst_nucleo), .push(n_nivel_val), .din(f_nivel_din), .full(f_nivel_llena),
        .pop(m_nivel_ready), .dout(f_nivel_dout), .empty(f_nivel_vacia), .count(f_nivel_ocupacion));
    assign m_nivel_valid = ~f_nivel_vacia;
    assign m_nivel_data = f_nivel_dout[15:0];
    assign irq = (c_estado_nuevo & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    sonometro #(.W(W), .K(K), .T(T), .F(F)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .x(n_x),
        .x_val(n_x_val),
        .nivel(n_nivel),
        .nivel_val(n_nivel_val)
    );
endmodule
