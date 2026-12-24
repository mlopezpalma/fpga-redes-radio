// Receptor de Mode S / ADS-B: magnitud, detector de preámbulo, decisión PPM
// y síndrome CRC-24. Una muestra IQ de 2 MS/s por val_in; un chip por muestra.
// El CRC es el de hdl/34c-crc con W = 24 y un bit por ciclo.
module adsb_rx #(
    parameter W = 12,               // bits con signo de I y Q
    parameter K = 4                 // media de pulsos > K · media de silencio
                                    // potencia de 2: producto = desplazamiento
) (
    input  wire                clk,
    input  wire                rst,
    input  wire signed [W-1:0] i_in,
    input  wire signed [W-1:0] q_in,
    input  wire                val_in,
    input  wire [W+1:0]        umbral,     // suma mínima de los 4 pulsos
    output reg  [111:0]        msg,        // alineado a la izquierda
    output reg                 largo,      // 1: 112 bits; 0: 56 bits
    output reg  [23:0]         sindrome,   // 0: DF17 o DF11 (II = 0) correcto
    output reg                 msg_val
);
    // ---- etapa 1: magnitud max + min/2, registrada
    wire [W-1:0] ai = i_in[W-1] ? -i_in : i_in;
    wire [W-1:0] aq = q_in[W-1] ? -q_in : q_in;
    wire [W-1:0] mx = (ai > aq) ? ai : aq;
    wire [W-1:0] mn = (ai > aq) ? aq : ai;
    reg  [W-1:0] mag;
    reg          mval;
    always @(posedge clk)
        if (rst) begin
            mag <= 0;
            mval <= 1'b0;
        end else begin
            mag <= mx + (mn >> 1);
            mval <= val_in;
        end

    // ---- ventana de 16 magnitudes: e[0] la más antigua, e[15] = mag
    reg  [W-1:0] v [1:15];
    wire [W-1:0] e [0:15];
    genvar c;
    generate
        for (c = 0; c < 15; c = c + 1) begin : g_ventana
            assign e[c] = v[c + 1];
        end
    endgenerate
    assign e[15] = mag;
    integer k;
    always @(posedge clk)
        if (rst)
            for (k = 1; k < 16; k = k + 1) v[k] <= 0;
        else if (mval)
            for (k = 1; k < 16; k = k + 1) v[k] <= e[k];

    // ---- detector: suma, razón y forma
    wire [W+7:0] p = e[0] + e[2] + e[7] + e[9];
    wire [W+7:0] s = e[4] + e[5] + e[11] + e[12] + e[13] + e[14];
    wire forma = (e[0] > e[1]) && (e[2] > e[1]) && (e[2] > e[3])
              && (e[7] > e[6]) && (e[7] > e[8]) && (e[9] > e[8]);
    wire [W+7:0] p3 = (p << 1) + p;                       // 3·p
    wire [W+7:0] sk = s << $clog2(2 * K);                 // 2·K·s
    wire det = mval && (p > umbral) && (p3 > sk) && forma;

    // ---- decisión PPM: primera mitad a, segunda mag; bit = a > mag
    reg         datos, mitad, lg, fin;
    reg [W-1:0] a;
    reg [6:0]   nbit;
    reg [111:0] sr;
    wire        bit_ppm = a > mag;
    wire        es_bit = mval && !det && datos && mitad;
    wire        lg_ya = (nbit == 0) ? bit_ppm : lg;       // DF ≥ 16: largo
    wire [6:0]  total = lg_ya ? 7'd112 : 7'd56;
    wire [23:0] crc;

    // paridad de los datos (todos menos los 24 últimos bits)
    crc_paralelo #(.W(24), .D(1), .POLY(24'hFFF409), .INIT(24'h0),
                   .XOROUT(24'h0), .REFLEJADO(0), .RESIDUO(24'h0)) u_crc (
        .clk(clk), .rst(rst), .inicio(nbit == 0), .dato(bit_ppm),
        .dato_val(es_bit && (nbit < total - 7'd24)), .crc(crc),
        .residuo_ok());

    always @(posedge clk)
        if (rst) begin
            datos <= 1'b0;
            mitad <= 1'b0;
            fin <= 1'b0;
            lg <= 1'b0;
            nbit <= 0;
            a <= 0;
            sr <= 0;
        end else begin
            fin <= 1'b0;
            if (det) begin                  // preámbulo: empieza (o reempieza)
                datos <= 1'b1;
                mitad <= 1'b0;
                nbit <= 0;
            end else if (mval && datos) begin
                mitad <= ~mitad;
                if (!mitad)
                    a <= mag;
                else begin
                    sr <= {sr[110:0], bit_ppm};
                    lg <= lg_ya;
                    nbit <= nbit + 1'b1;
                    if (nbit + 1'b1 == total) begin
                        datos <= 1'b0;
                        fin <= 1'b1;
                    end
                end
            end
        end

    // ---- salida: un ciclo después del último bit
    always @(posedge clk)
        if (rst)
            msg_val <= 1'b0;
        else begin
            msg_val <= fin;
            if (fin) begin
                msg <= lg ? sr : {sr[55:0], 56'd0};
                largo <= lg;
                sindrome <= crc ^ sr[23:0];
            end
        end
endmodule
