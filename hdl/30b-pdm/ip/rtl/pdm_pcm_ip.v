// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// 30b-pdm: la IP «Micrófono PDM a PCM» sin bus: registros, flujos e interrupción alrededor del
// núcleo pdm_pcm. Los envoltorios pdm_pcm_axi, pdm_pcm_avalon y pdm_pcm_wb le ponen el bus.
// Bus interno: escritura con wr_en (un ciclo); lectura combinacional de rd_idx.
module pdm_pcm_ip #(
    parameter DIVP = 4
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
    output wire          m_y_valid,
    input  wire          m_y_ready,
    output wire [15:0]   m_y_data,
    output wire          irq,
    output wire          pdm_clk,
    input  wire          pdm_dat
);
    localparam R = 64;
    localparam N = 4;
    localparam WOUT = 16;
    // un hilo por puerto del núcleo
    wire n_rst;
    wire n_pdm_clk;
    wire n_pdm_dat;
    wire [15:0] n_y;
    wire n_y_val;
    // máscara de los bytes que se escriben
    wire [31:0] m = {{8{wr_strb[3]}}, {8{wr_strb[2]}}, {8{wr_strb[1]}}, {8{wr_strb[0]}}};
    wire [31:0] wm = wr_data & m;
    // campos de los registros
    localparam [31:0] c_id_valor = 32'h30B00100;
    reg  c_ctrl_en;
    reg  c_ctrl_irq_en;
    reg  c_estado_desb;
    wire [4:0] c_estado_ocupacion;
    localparam [7:0] c_diezmado_valor = R;
    wire rst_nucleo = rst | ~c_ctrl_en;
    wire [4:0] f_y_ocupacion;
    wire f_y_desborde;

    // ---- lo que pone a 1 los w1c, en el dominio del bus
    wire ps_c_estado_desb = f_y_desborde;

    // ---- escritura
    always @(posedge clk) begin
        if (rst) begin
            c_ctrl_en <= 1'd0;
            c_ctrl_irq_en <= 1'd0;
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
            c_estado_desb <= (c_estado_desb & ~((wr_en && wr_idx == 2'd2) ? wm[0] : 1'd0)) | ps_c_estado_desb;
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
            2'd2: rd_data = {19'd0, c_estado_ocupacion, 7'd0, c_estado_desb};   // ESTADO
            2'd3: rd_data = {24'd0, c_diezmado_valor};   // DIEZMADO
            default: begin
                rd_data = 32'd0;
                rd_err = 1'b1;
            end
        endcase
    end

    // ---- campos ↔ núcleo
    assign c_estado_ocupacion = f_y_ocupacion;
    assign n_rst = rst_nucleo;
    // ---- flujo de salida y
    wire signed [15:0] e_y = n_y;
    wire [15:0] d_y = $signed(e_y);
    wire [15:0] f_y_din = {d_y};
    wire [15:0] f_y_dout;
    wire f_y_llena, f_y_vacia;
    assign f_y_desborde = n_y_val & f_y_llena;
    pdm_pcm_fifo #(.W(16), .AW(4)) fifo_y (
        .clk(clk), .rst(rst_nucleo), .push(n_y_val), .din(f_y_din), .full(f_y_llena),
        .pop(m_y_ready), .dout(f_y_dout), .empty(f_y_vacia), .count(f_y_ocupacion));
    assign m_y_valid = ~f_y_vacia;
    assign m_y_data = f_y_dout[15:0];
    assign irq = (c_estado_desb & c_ctrl_irq_en);
    assign pdm_clk = n_pdm_clk;
    assign n_pdm_dat = pdm_dat;

    pdm_pcm #(.DIVP(DIVP), .R(R), .N(N), .WOUT(WOUT)) nucleo (
        .clk(clk),
        .rst(n_rst),
        .pdm_clk(n_pdm_clk),
        .pdm_dat(n_pdm_dat),
        .y(n_y),
        .y_val(n_y_val)
    );
endmodule
