// 49a-lvds-iq: desentramado del bus LVDS de recepción del AD9361 (UG-570).
// Tras los IDDR llegan, en cada ciclo de clk = DATA_CLK, la palabra de 6 bits
// del flanco de subida (d_r) y la del de bajada (d_f), con su bit de trama.
// Orden: IMSB, QMSB, ILSB, QLSB (1R1T) o I1M, Q1M, I1L, Q1L, I2M, Q2M, I2L,
// Q2L (2R2T); RX_FRAME al 50 %: alto en el canal 1 (o en los MSB en 1R1T).
module lvds_iq (
    input  wire              clk,
    input  wire              rst,
    input  wire              modo2r,       // 0: 1R1T; 1: 2R2T
    input  wire [5:0]        d_r,          // palabra del flanco de subida
    input  wire [5:0]        d_f,          // palabra del flanco de bajada
    input  wire              fr_r,         // RX_FRAME en la subida
    input  wire              fr_f,         // RX_FRAME en la bajada
    output reg signed [11:0] i0, q0, i1, q1,
    output reg               val,          // muestra nueva en i0, q0 (e i1, q1)
    output reg               err,          // trama fuera de su sitio (un ciclo)
    output reg               eng           // enganchado a la trama
);
    // ---- etapa 1: entradas registradas y la palabra de bajada anterior
    reg [5:0] r_r, r_f, p_f;
    reg       r_frr, r_frf, p_frf;
    always @(posedge clk) begin
        {r_r, r_f, r_frr, r_frf} <= {d_r, d_f, fr_r, fr_f};
        {p_f, p_frf}             <= {r_f, r_frf};
    end
    // ---- etapa 2: par alineado (fase 0: {subida, bajada}; fase 1: {bajada
    // anterior, subida}); si la trama sube dentro del par, se cambia de fase
    reg       fase, pv, fa, fb, fb_ant;
    reg [5:0] a, b;
    wire [5:0] sa  = fase ? p_f   : r_r;
    wire [5:0] sb  = fase ? r_r   : r_f;
    wire       sfa = fase ? p_frf : r_frr;
    wire       sfb = fase ? r_frr : r_frf;
    always @(posedge clk)
        if (rst) begin
            {fase, pv, fa, fb, fb_ant} <= 5'b0;
        end else begin
            {a, b, fa, fb} <= {sa, sb, sfa, sfb};
            pv <= 1'b1;
            if (pv) fb_ant <= fb;
            if (sfb && !sfa) fase <= ~fase;
        end
    // ---- etapa 3: posición en la trama, ensamblado de 12 bits y comprobación
    reg  [1:0] pos;
    reg        buena;
    reg  [5:0] im, qm;
    reg signed [11:0] ti0, tq0;
    wire       inicio = fa && !fb_ant;
    wire [1:0] p      = inicio ? 2'd0 : pos;
    wire [1:0] ult    = modo2r ? 2'd3 : 2'd1;
    wire       esp    = (p == 2'd0) || (modo2r && p == 2'd1);
    wire       ok     = (fa == esp) && (fb == esp);
    wire       n_eng  = inicio ? 1'b1 : (eng ? ok : 1'b0);
    wire       n_buena = inicio ? ok : (eng ? (buena & ok) : buena);
    wire signed [11:0] xi = {im, a};
    wire signed [11:0] xq = {qm, b};
    always @(posedge clk)
        if (rst) begin
            {pos, eng, buena, val, err} <= 6'b0;
            {im, qm} <= 12'd0;
            {ti0, tq0, i0, q0, i1, q1} <= 72'd0;
        end else begin
            val <= 1'b0;
            err <= 1'b0;
            if (pv) begin
                eng   <= n_eng;
                buena <= n_buena;
                err   <= inicio ? (eng && pos != 2'd0) : (eng && !ok);
                pos   <= (p == ult) ? 2'd0 : p + 2'd1;
                if (!p[0]) begin
                    im <= a;
                    qm <= b;
                end else if (p == 2'd1 && modo2r) begin
                    ti0 <= xi;
                    tq0 <= xq;
                end else if (p == ult) begin
                    if (modo2r) begin
                        {i0, q0, i1, q1} <= {ti0, tq0, xi, xq};
                    end else begin
                        {i0, q0} <= {xi, xq};
                    end
                    val <= n_eng & n_buena;
                end
            end
        end
endmodule
