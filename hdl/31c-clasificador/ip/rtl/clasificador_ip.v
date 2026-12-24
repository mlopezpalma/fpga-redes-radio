// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 31c-clasificador: la IP «Clasificador de sonidos» sin bus: registros, flujos e interrupción alrededor del
// núcleo clasificador. Los envoltorios clasificador_axi, clasificador_avalon y clasificador_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module clasificador_ip (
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
    output wire          m_clase_valid,
    input  wire          m_clase_ready,
    output wire [7:0]    m_clase_data,
    output wire          irq
);
    localparam W = 16;
    localparam LN = 9;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_val_ent;
    wire [15:0] n_x;
    wire n_val_sal;
    wire [1:0] n_clase;
    wire [23:0] n_punt;
    wire [9:0] n_f0;
    wire [9:0] n_f1;
    wire [9:0] n_f2;
    wire [9:0] n_f3;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h31C00100;
    reg  c_ctrl_irq_en;
    reg  c_estado_trama;
    reg  c_estado_desb;
    wire [1:0] c_clase_valor;
    wire [23:0] c_punt_valor;
    wire [9:0] c_rasgos_f0;
    wire [9:0] c_rasgos_f1;
    wire [9:0] c_rasgos_f2;
    wire [9:0] c_rasgo3_valor;
    localparam [15:0] c_muestras_valor = 1 << LN;
    wire rst_nucleo = rst;
    wire [2:0] f_clase_ocupacion;
    wire f_clase_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_trama = n_val_sal;
    wire ps_c_estado_desb = f_clase_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_irq_en <= 1'd0;
            c_estado_trama <= 1'd0;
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
            c_estado_trama <= (c_estado_trama & ~((wr_en && wr_idx == 3'd2) ? wm[0] : 1'd0)) | ps_c_estado_trama;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 3'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5, 3'd6, 3'd7: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {31'd0, c_ctrl_irq_en};   // CTRL
            3'd2: rd_data = {30'd0, c_estado_desb, c_estado_trama};   // ESTADO
            3'd3: rd_data = {30'd0, c_clase_valor};   // CLASE
            3'd4: rd_data = {8'd0, c_punt_valor};   // PUNT
            3'd5: rd_data = {2'd0, c_rasgos_f2, c_rasgos_f1, c_rasgos_f0};   // RASGOS
            3'd6: rd_data = {22'd0, c_rasgo3_valor};   // RASGO3
            3'd7: rd_data = {16'd0, c_muestras_valor};   // MUESTRAS
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    reg [1:0] cap_c_clase_valor;
    always @(posedge clk)
        if (rst_nucleo) cap_c_clase_valor <= 2'd0;
        else if (n_val_sal) cap_c_clase_valor <= n_clase;
    assign c_clase_valor = cap_c_clase_valor;
    reg [23:0] cap_c_punt_valor;
    always @(posedge clk)
        if (rst_nucleo) cap_c_punt_valor <= 24'd0;
        else if (n_val_sal) cap_c_punt_valor <= n_punt;
    assign c_punt_valor = cap_c_punt_valor;
    reg [9:0] cap_c_rasgos_f0;
    always @(posedge clk)
        if (rst_nucleo) cap_c_rasgos_f0 <= 10'd0;
        else if (n_val_sal) cap_c_rasgos_f0 <= n_f0;
    assign c_rasgos_f0 = cap_c_rasgos_f0;
    reg [9:0] cap_c_rasgos_f1;
    always @(posedge clk)
        if (rst_nucleo) cap_c_rasgos_f1 <= 10'd0;
        else if (n_val_sal) cap_c_rasgos_f1 <= n_f1;
    assign c_rasgos_f1 = cap_c_rasgos_f1;
    reg [9:0] cap_c_rasgos_f2;
    always @(posedge clk)
        if (rst_nucleo) cap_c_rasgos_f2 <= 10'd0;
        else if (n_val_sal) cap_c_rasgos_f2 <= n_f2;
    assign c_rasgos_f2 = cap_c_rasgos_f2;
    reg [9:0] cap_c_rasgo3_valor;
    always @(posedge clk)
        if (rst_nucleo) cap_c_rasgo3_valor <= 10'd0;
        else if (n_val_sal) cap_c_rasgo3_valor <= n_f3;
    assign c_rasgo3_valor = cap_c_rasgo3_valor;
    assign n_rst = rst_nucleo;
    // ---- flujo de entrada x
    assign s_x_ready = 1'b1;
    assign n_val_ent = s_x_valid & s_x_ready;
    assign n_x = s_x_data[15:0];
    // ---- flujo de salida clase
    wire [1:0] e_clase = n_clase;
    wire [7:0] d_clase = e_clase;
    wire [7:0] f_clase_din = {d_clase};
    wire [7:0] f_clase_dout;
    wire f_clase_llena, f_clase_vacia;
    assign f_clase_desborde = n_val_sal & f_clase_llena;
    clasificador_fifo #(.W(8), .AW(2)) fifo_clase (
        .clk(clk), .rst(rst_nucleo), .push(n_val_sal), .din(f_clase_din), .full(f_clase_llena),
        .pop(m_clase_ready), .dout(f_clase_dout), .empty(f_clase_vacia), .count(f_clase_ocupacion));
    assign m_clase_valid = ~f_clase_vacia;
    assign m_clase_data = f_clase_dout[7:0];
    assign irq = (c_estado_trama & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    clasificador #(.W(W), .LN(LN)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .val_ent(n_val_ent),
        .x(n_x),
        .val_sal(n_val_sal),
        .clase(n_clase),
        .punt(n_punt),
        .f0(n_f0),
        .f1(n_f1),
        .f2(n_f2),
        .f3(n_f3)
    );
endmodule
