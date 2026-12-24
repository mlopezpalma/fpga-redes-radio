// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 19b-soc-picorv32: la IP «SoC PicoRV32 con acelerador» sin bus: registros, flujos e interrupción alrededor del
// núcleo soc. Los envoltorios soc_axi, soc_avalon y soc_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module soc_ip (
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
    output wire          m_salida_valid,
    input  wire          m_salida_ready,
    output wire [31:0]   m_salida_data,
    output wire          irq
);
    // un hilo por puerto del núcleo
    wire n_rst;
    wire [31:0] n_salida;
    wire n_salida_val;
    wire n_trap;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h19B00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_dato;
    wire c_estado_trap;
    reg  c_estado_desb;
    wire [4:0] c_estado_ocupacion;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [4:0] f_salida_ocupacion;
    wire f_salida_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_dato = n_salida_val;
    wire ps_c_estado_desb = f_salida_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
            c_estado_dato <= 1'd0;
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
            c_estado_dato <= (c_estado_dato & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_dato;
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[2] : 1'd0)) | ps_c_estado_desb;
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
            2'd2: rd_data = {19'd0, c_estado_ocupacion, 5'd0, c_estado_desb, c_estado_trap, c_estado_dato};   // ESTADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_trap = n_trap;
    assign c_estado_ocupacion = f_salida_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida salida
    wire [31:0] e_salida = n_salida;
    wire [31:0] d_salida = e_salida;
    wire [31:0] f_salida_din = {d_salida};
    wire [31:0] f_salida_dout;
    wire f_salida_llena, f_salida_vacia;
    assign f_salida_desborde = n_salida_val & f_salida_llena;
    soc_fifo #(.W(32), .AW(4)) fifo_salida (
        .clk(clk), .rst(rst_nucleo), .push(n_salida_val), .din(f_salida_din), .full(f_salida_llena),
        .pop(m_salida_ready), .dout(f_salida_dout), .empty(f_salida_vacia), .count(f_salida_ocupacion));
    assign m_salida_valid = ~f_salida_vacia;
    assign m_salida_data = f_salida_dout[31:0];
    assign irq = (c_estado_dato & c_ctrl_irq_en) | (c_estado_trap & c_ctrl_irq_en) | (c_estado_desb & c_ctrl_irq_en);

    soc nucleo (
        .clk(clk),
        .rst(n_rst),
        .salida(n_salida),
        .salida_val(n_salida_val),
        .trap(n_trap)
    );
endmodule
