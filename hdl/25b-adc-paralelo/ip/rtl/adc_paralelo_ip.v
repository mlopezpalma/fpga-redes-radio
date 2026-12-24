// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 25b-adc-paralelo: la IP «Interfaz de ADC paralelo» sin bus: registros, flujos e interrupción alrededor del
// núcleo adc_paralelo. Los envoltorios adc_paralelo_axi, adc_paralelo_avalon y adc_paralelo_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module adc_paralelo_ip #(
    parameter DIV = 2,
    parameter BINARIO = 1
) (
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
    output wire          m_muestra_valid,
    input  wire          m_muestra_ready,
    output wire [15:0]   m_muestra_data,
    output wire          m_suma_valid,
    input  wire          m_suma_ready,
    output wire [15:0]   m_suma_data,
    output wire          irq,
    input  wire [11:0]   d_adc,
    input  wire          otr,
    output wire          adc_clk
);
    localparam W = 12;
    localparam K = 4;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [11:0] n_d_adc;
    wire n_otr;
    wire n_adc_clk;
    wire [11:0] n_muestra;
    wire n_val;
    wire [15:0] n_suma;
    wire n_val_suma;
    wire [15:0] n_recortes;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h25B00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_desb;
    reg  c_estado_desb_suma;
    wire [15:0] c_recortes_valor;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [4:0] f_muestra_ocupacion;
    wire f_muestra_desborde;
    wire [2:0] f_suma_ocupacion;
    wire f_suma_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_muestra_desborde;
    wire ps_c_estado_desb_suma = f_suma_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_desb <= 1'd0;
            c_estado_desb_suma <= 1'd0;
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
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_desb;
            c_estado_desb_suma <= (c_estado_desb_suma & ~((wr_en && wr_idx == 2'd2) ? wm[1] : 1'd0)) | ps_c_estado_desb_suma;
        end
    end
    always @(*) begin
        case (wr_idx)
            2'd0, 2'd1, 2'd2, 2'd3: wr_err = 1'b0;
            default: wr_err = 1'b1;
        endcase
    end

    // ---- lectura
    always @(*) begin
        rd_err = 1'b0;
        case (rd_idx)
            2'd0: rd_data = c_id_valor;   // ID
            2'd1: rd_data = {30'd0, c_ctrl_irq_en, c_ctrl_en};   // CTRL
            2'd2: rd_data = {30'd0, c_estado_desb_suma, c_estado_desb};   // ESTADO
            2'd3: rd_data = {16'd0, c_recortes_valor};   // RECORTES
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_recortes_valor = n_recortes;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida muestra
    wire signed [11:0] e_muestra = n_muestra;
    wire [15:0] d_muestra = $signed(e_muestra);
    wire [15:0] f_muestra_din = {d_muestra};
    wire [15:0] f_muestra_dout;
    wire f_muestra_llena, f_muestra_vacia;
    assign f_muestra_desborde = n_val & f_muestra_llena;
    adc_paralelo_fifo #(.W(16), .AW(4)) fifo_muestra (
        .clk(clk), .rst(rst_nucleo), .push(n_val), .din(f_muestra_din), .full(f_muestra_llena),
        .pop(m_muestra_ready), .dout(f_muestra_dout), .empty(f_muestra_vacia), .count(f_muestra_ocupacion));
    assign m_muestra_valid = ~f_muestra_vacia;
    assign m_muestra_data = f_muestra_dout[15:0];
    // ---- flujo de salida suma
    wire signed [15:0] e_suma = n_suma;
    wire [15:0] d_suma = $signed(e_suma);
    wire [15:0] f_suma_din = {d_suma};
    wire [15:0] f_suma_dout;
    wire f_suma_llena, f_suma_vacia;
    assign f_suma_desborde = n_val_suma & f_suma_llena;
    adc_paralelo_fifo #(.W(16), .AW(2)) fifo_suma (
        .clk(clk), .rst(rst_nucleo), .push(n_val_suma), .din(f_suma_din), .full(f_suma_llena),
        .pop(m_suma_ready), .dout(f_suma_dout), .empty(f_suma_vacia), .count(f_suma_ocupacion));
    assign m_suma_valid = ~f_suma_vacia;
    assign m_suma_data = f_suma_dout[15:0];
    assign irq = (c_estado_desb & c_ctrl_irq_en) | (c_estado_desb_suma & c_ctrl_irq_en);
    assign n_d_adc = d_adc;
    assign n_otr = otr;
    assign adc_clk = n_adc_clk;

    adc_paralelo #(.W(W), .K(K), .DIV(DIV), .BINARIO(BINARIO)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .d_adc(n_d_adc),
        .otr(n_otr),
        .adc_clk(n_adc_clk),
        .muestra(n_muestra),
        .val(n_val),
        .suma(n_suma),
        .val_suma(n_val_suma),
        .recortes(n_recortes)
    );
endmodule
