// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 21a-pwm-axil: la IP «PWM de 4 canales» sin bus: registros, flujos e interrupción alrededor del
// núcleo pwm_nucleo. Los envoltorios pwm_axi, pwm_avalon y pwm_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module pwm_ip (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire          wr_en,
    input  wire [3:0]    wr_idx,
    input  wire [31:0]   wr_data,
    input  wire [3:0]    wr_strb,
    output reg           wr_err,
    input  wire [3:0]    rd_idx,
    output reg  [31:0]   rd_data,
    output reg           rd_err,
    output wire          irq,
    output wire [3:0]    pwm_o
);
    localparam W = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_en;
    wire [7:0] n_presc;
    wire [15:0] n_periodo;
    wire [15:0] n_cmp0;
    wire [15:0] n_cmp1;
    wire [15:0] n_cmp2;
    wire [15:0] n_cmp3;
    wire [15:0] n_cuenta;
    wire n_fin_set;
    wire [3:0] n_pwm_o;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h21A00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  [7:0] c_ctrl_presc;
    reg  c_estado_fin;
    reg  [15:0] c_periodo_valor;
    wire [15:0] c_cuenta_valor;
    reg  [15:0] c_cmp0_valor;
    reg  [15:0] c_cmp1_valor;
    reg  [15:0] c_cmp2_valor;
    reg  [15:0] c_cmp3_valor;
    wire rst_nucleo = rst;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_fin = n_fin_set;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_ctrl_presc <= 8'd0;
            c_estado_fin <= 1'd0;
            c_periodo_valor <= 16'd65535;
            c_cmp0_valor <= 16'd0;
            c_cmp1_valor <= 16'd0;
            c_cmp2_valor <= 16'd0;
            c_cmp3_valor <= 16'd0;
        end else begin
            if (wr_en) begin
                case (wr_idx)
                    4'd1: begin   // CTRL
                        c_ctrl_en <= (c_ctrl_en & ~m[0]) | wm[0];
                        c_ctrl_irq_en <= (c_ctrl_irq_en & ~m[1]) | wm[1];
                        c_ctrl_presc <= (c_ctrl_presc & ~m[15:8]) | wm[15:8];
                    end
                    4'd3: begin   // PERIODO
                        c_periodo_valor <= (c_periodo_valor & ~m[15:0]) | wm[15:0];
                    end
                    4'd5: begin   // CMP0
                        c_cmp0_valor <= (c_cmp0_valor & ~m[15:0]) | wm[15:0];
                    end
                    4'd6: begin   // CMP1
                        c_cmp1_valor <= (c_cmp1_valor & ~m[15:0]) | wm[15:0];
                    end
                    4'd7: begin   // CMP2
                        c_cmp2_valor <= (c_cmp2_valor & ~m[15:0]) | wm[15:0];
                    end
                    4'd8: begin   // CMP3
                        c_cmp3_valor <= (c_cmp3_valor & ~m[15:0]) | wm[15:0];
                    end
                    default: ;
                endcase
            end
            // w1c: escribir 1 borra; el núcleo pone a 1 y gana a un borrado simultáneo
            c_estado_fin <= (c_estado_fin & ~((wr_en && wr_idx == 4'd2) ? wm[0] : 1'd0)) | ps_c_estado_fin;
        end
    end
    always @(*) begin
        case (wr_idx)
            4'd0, 4'd1, 4'd2, 4'd3, 4'd4, 4'd5, 4'd6, 4'd7, 4'd8: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            4'd0: rd_data = c_id_valor;   // ID
            4'd1: rd_data = {16'd0, c_ctrl_presc, 6'd0, c_ctrl_irq_en, c_ctrl_en};   // CTRL
            4'd2: rd_data = {31'd0, c_estado_fin};   // ESTADO
            4'd3: rd_data = {16'd0, c_periodo_valor};   // PERIODO
            4'd4: rd_data = {16'd0, c_cuenta_valor};   // CUENTA
            4'd5: rd_data = {16'd0, c_cmp0_valor};   // CMP0
            4'd6: rd_data = {16'd0, c_cmp1_valor};   // CMP1
            4'd7: rd_data = {16'd0, c_cmp2_valor};   // CMP2
            4'd8: rd_data = {16'd0, c_cmp3_valor};   // CMP3
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign n_en = c_ctrl_en;
    assign n_presc = c_ctrl_presc;
    assign n_periodo = c_periodo_valor;
    assign c_cuenta_valor = n_cuenta;
    assign n_cmp0 = c_cmp0_valor;
    assign n_cmp1 = c_cmp1_valor;
    assign n_cmp2 = c_cmp2_valor;
    assign n_cmp3 = c_cmp3_valor;
    assign n_rst = rst_nucleo;
    assign irq = (c_estado_fin & c_ctrl_irq_en);
    assign pwm_o = n_pwm_o;

    pwm_nucleo #(.W(W)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .en(n_en),
        .presc(n_presc),
        .periodo(n_periodo),
        .cmp0(n_cmp0),
        .cmp1(n_cmp1),
        .cmp2(n_cmp2),
        .cmp3(n_cmp3),
        .cuenta(n_cuenta),
        .fin_set(n_fin_set),
        .pwm_o(n_pwm_o)
    );
endmodule
