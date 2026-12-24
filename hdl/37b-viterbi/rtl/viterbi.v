// Decodificador de Viterbi de tasa 1/2 con decisión blanda y trama terminada.
// Un paso del enrejado por ciclo: 2^(K-1) unidades ACS en paralelo con métricas
// módulo 2^W; las decisiones (un bit por estado) se guardan en una BRAM. Con
// fin, el rastreo recorre la BRAM hacia atrás desde el estado 0 y da un bit por
// ciclo, de la última posición de información a la primera.
module viterbi #(
    parameter K = 7,                 // longitud de restricción
    parameter G0 = 7'o171,           // generadores (IEEE 802.11, DVB-S, CCSDS)
    parameter G1 = 7'o133,
    parameter Q = 3,                 // bits del símbolo blando
    parameter W = 9,                 // bits de las métricas (módulo 2^W)
    parameter A = 9,                 // la trama cabe en 2^A pasos (con las colas)
    parameter PEN = (K - 1) * 2 * ((1 << Q) - 1) + 1   // métrica inicial, s != 0
) (
    input  wire         clk,
    input  wire         rst,
    input  wire         inicio,      // nueva trama (en un ciclo sin símbolo)
    input  wire         val_ent,
    input  wire [Q-1:0] r0,          // 0: «seguro que 0»; 2^Q-1: «seguro que 1»
    input  wire [Q-1:0] r1,
    input  wire         fin,         // tras el último símbolo: empieza el rastreo
    output reg          val_sal,
    output reg          bit_sal,
    output reg  [A-1:0] pos_sal,
    output wire         ocupado
);
    localparam S = 1 << (K - 1);
    localparam [Q-1:0] LMAX = (1 << Q) - 1;

    function integer paridad(input integer v);
        integer i;
        begin
            paridad = 0;
            for (i = 0; i < 32; i = i + 1)
                paridad = paridad ^ ((v >> i) & 1);
        end
    endfunction

    // ---- métricas de rama: las cuatro posibles parejas de bits esperados
    wire [Q:0] d00 = r0 + r1;                        // esperado 00
    wire [Q:0] d01 = r0 + (LMAX - r1);               // c0 = 0, c1 = 1
    wire [Q:0] d10 = (LMAX - r0) + r1;
    wire [Q:0] d11 = (LMAX - r0) + (LMAX - r1);
    wire [4*W-1:0] bm = {{(W-Q-1){1'b0}}, d11, {(W-Q-1){1'b0}}, d10,
                         {(W-Q-1){1'b0}}, d01, {(W-Q-1){1'b0}}, d00};

    // ---- unidades ACS: sumar, comparar (módulo 2^W) y elegir
    reg  [S*W-1:0] m;                                // métricas de camino
    wire [S*W-1:0] m_nueva;
    wire [S-1:0]   dec;                              // bit bajo del predecesor
    genvar j;
    generate
        for (j = 0; j < S; j = j + 1) begin : acs
            localparam integer U = j >> (K - 2);     // bit que entra
            localparam integer P0 = (j << 1) & (S - 1);
            localparam integer R0 = (U << (K - 1)) | P0;       // registro desde P0
            localparam integer R1 = R0 | 1;                    // desde P0 + 1
            localparam integer L0 = 2 * paridad(R0 & G0) + paridad(R0 & G1);
            localparam integer L1 = 2 * paridad(R1 & G0) + paridad(R1 & G1);
            wire [W-1:0] a = m[P0*W +: W] + bm[L0*W +: W];
            wire [W-1:0] b = m[(P0+1)*W +: W] + bm[L1*W +: W];
            wire [W-1:0] dif = a - b;
            assign dec[j] = !dif[W-1] && (dif != 0);  // a > b módulo 2^W
            assign m_nueva[j*W +: W] = dec[j] ? b : a;
        end
    endgenerate

    // ---- memoria de decisiones (BRAM): escritura al avanzar, lectura al rastrear
    reg [S-1:0] mem [0:(1<<A)-1];
    reg [S-1:0] dout;
    reg [A:0]   t;                                   // pasos guardados
    reg [A-1:0] ptr;                                 // dirección que se lee
    reg [A:0]   quedan;                              // pasos por leer
    reg [A:0]   limite;                              // t - (K-1): sin colas
    reg         dval;                                // dout es válido
    reg [A-1:0] dpos;                                // paso al que pertenece dout
    reg [K-2:0] s;                                   // estado del rastreo

    always @(posedge clk) begin
        if (val_ent && !inicio)
            mem[t[A-1:0]] <= dec;
        dout <= mem[ptr];
    end

    always @(posedge clk) begin
        if (rst) begin
            t <= 0;
            quedan <= 0;
            dval <= 1'b0;
            val_sal <= 1'b0;
        end else begin
            // avance del enrejado
            if (inicio) begin
                m <= {{(S-1){PEN[W-1:0]}}, {W{1'b0}}};
                t <= 0;
            end else if (val_ent) begin
                m <= m_nueva;
                t <= t + 1'b1;
            end
            // rastreo: la lectura de la BRAM va un ciclo por delante del estado
            if (fin) begin
                ptr <= t[A-1:0] - 1'b1;
                quedan <= t;
                limite <= t - (K - 1);
                s <= 0;
                dval <= 1'b0;
            end else if (quedan != 0) begin
                ptr <= ptr - 1'b1;
                quedan <= quedan - 1'b1;
                dval <= 1'b1;
                dpos <= ptr;
            end else
                dval <= 1'b0;
            if (dval && !fin) begin
                bit_sal <= s[K-2];                   // el bit que llevó a s
                pos_sal <= dpos;
                val_sal <= ({1'b0, dpos} < limite);   // las colas no salen
                s <= {s[K-3:0], dout[s]};            // predecesor elegido
            end else
                val_sal <= 1'b0;
        end
    end

    assign ocupado = (quedan != 0) || dval;
endmodule
