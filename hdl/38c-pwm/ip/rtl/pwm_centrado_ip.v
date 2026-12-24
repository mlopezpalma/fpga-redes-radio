// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 38c-pwm: la IP «PWM centrado con tiempo muerto» sin bus: registros, flujos e interrupción alrededor del
// núcleo pwm_centrado. Los envoltorios pwm_centrado_axi, pwm_centrado_avalon y pwm_centrado_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module pwm_centrado_ip (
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
    output wire          irq,
    output wire          alto,
    output wire          bajo,
    output wire          inicio
);
    localparam W = 12;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [11:0] n_per;
    wire [11:0] n_ciclo;
    wire [7:0] n_tm;
    wire n_alto;
    wire n_bajo;
    wire n_inicio;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h38C00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_valle;
    reg  [11:0] c_per_valor;
    reg  [11:0] c_ciclo_valor;
    reg  [7:0] c_tm_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_valle = n_inicio;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_valle <= 1'd0;
            c_per_valor <= 12'd10;
            c_ciclo_valor <= 12'd0;
            c_tm_valor <= 8'd1;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    3'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                    end
                    3'd3: begin   // PER
                        c_per_valor <= (c_per_valor & ~m[11:0]) | wm[11:0];
                    end
                    3'd4: begin   // CICLO
                        c_ciclo_valor <= (c_ciclo_valor & ~m[11:0]) | wm[11:0];
                    end
                    3'd5: begin   // TM
                        c_tm_valor <= (c_tm_valor & ~m[7:0]) | wm[7:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_valle <= (c_estado_valle & ~((wr_en && wr_idx == 3'd2) ? wm[0] : 1'd0)) | ps_c_estado_valle;
        end
    end
    always @(*) begin
        case (wr_idx)
            3'd0, 3'd1, 3'd2, 3'd3, 3'd4, 3'd5: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            3'd0: rd_data = c_id_valor;   // ID
            3'd1: rd_data = {30'd0, c_ctrl_irq_en, c_ctrl_en};   // CTRL
            3'd2: rd_data = {31'd0, c_estado_valle};   // ESTADO
            3'd3: rd_data = {20'd0, c_per_valor};   // PER
            3'd4: rd_data = {20'd0, c_ciclo_valor};   // CICLO
            3'd5: rd_data = {24'd0, c_tm_valor};   // TM
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_per = c_per_valor;
    assign n_ciclo = c_ciclo_valor;
    assign n_tm = c_tm_valor;
    assign n_rst = rst_nucleo;
    assign irq = (c_estado_valle & c_ctrl_irq_en);
    assign alto = n_alto;
    assign bajo = n_bajo;
    assign inicio = n_inicio;

    pwm_centrado #(.W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .per(n_per),
        .ciclo(n_ciclo),
        .tm(n_tm),
        .alto(n_alto),
        .bajo(n_bajo),
        .inicio(n_inicio)
    );
endmodule
