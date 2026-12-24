// Controlador de SDRAM SDR (24a): una orden por ciclo, ráfaga de 1, en orden.
// Inicialización, ACTIVATE/READ/WRITE con fila abierta (ABIERTA = 1) o con
// autoprecarga (ABIERTA = 0) y refresco cada TREFI ciclos. Tiempos en ciclos;
// los valores por defecto son los de la EM638325-6 a 100 MHz (ver cap24.py).
// Dirección de palabra: {fila, banco, columna}.
// Ejercicio 23.10: contadores de aciertos, bancos cerrados, conflictos y ciclos.
module sdram_contadores #(
    parameter DW = 32, BW = 2, RW = 11, CW = 8, AW = 11,
    parameter CL = 2, TRCD = 2, TRP = 2, TRAS = 5, TRC = 6, TRRD = 2,
    parameter TWR = 2, TRFC = 6, TMRD = 2, TREFI = 1560, TINIT = 20000,
    parameter ABIERTA = 1
) (
    input  wire                   clk,
    input  wire                   rst,
    // interfaz de usuario: petición con val/listo, lectura con lec_val
    input  wire                   pet_val,
    output wire                   pet_listo,
    input  wire                   pet_esc,
    input  wire [RW+BW+CW-1:0]    pet_dir,
    input  wire [DW-1:0]          pet_dato,
    input  wire [DW/8-1:0]        pet_mas,      // 1 = byte que no se escribe
    output reg                    lec_val,
    output reg  [DW-1:0]          lec_dato,
    output wire                   iniciada,
    // contadores de rendimiento (desde el reset)
    output reg  [31:0]            n_acierto,    // petición servida sin ACT
    output reg  [31:0]            n_cerrado,    // petición que necesitó ACT
    output reg  [31:0]            n_conflicto,  // petición que necesitó PRE y ACT
    output reg  [31:0]            n_ciclos,     // ciclos en marcha
    // patillas de la SDRAM (registradas)
    output reg                    sd_cs_n, sd_ras_n, sd_cas_n, sd_we_n,
    output reg  [BW-1:0]          sd_ba,
    output reg  [AW-1:0]          sd_a,
    output reg  [DW/8-1:0]        sd_dqm,
    output reg  [DW-1:0]          sd_dq_o,
    output reg                    sd_dq_oe,
    input  wire [DW-1:0]          sd_dq_i
);
    localparam NB = 1 << BW;
    // órdenes {ras_n, cas_n, we_n}
    localparam [2:0] O_NOP = 3'b111, O_ACT = 3'b011, O_RD = 3'b101,
                     O_WR = 3'b100, O_PRE = 3'b010, O_REF = 3'b001,
                     O_MRS = 3'b000;
    // estados de la inicialización y de marcha
    localparam [2:0] S_ESPERA = 0, S_PALL = 1, S_REF1 = 2, S_REF2 = 3,
                     S_MRS = 4, S_MARCHA = 5;
    localparam [AW-1:0] MODO = (CL << 4);          // ráfaga 1, secuencial
    localparam [7:0] T_RCD = TRCD - 1, T_RP = TRP - 1, T_RAS = TRAS - 1,
                     T_RC = TRC - 1, T_RRD = TRRD - 1, T_WR = TWR - 1,
                     T_RFC = TRFC - 1, T_MRD = TMRD - 1, T_DAL = TWR + TRP - 1,
                     T_RDA = TRP;           // READ con AP: cierra 1 ciclo después

    reg [2:0]  estado;
    reg [15:0] espera;                 // cuenta de la inicialización
    reg [15:0] cuenta_ref;             // ciclos desde el último refresco pedido
    reg        ref_pend;
    // contadores por banco: cero = la orden ya se puede dar
    reg [7:0]  c_rcd [0:NB-1];         // ACT → READ/WRITE
    reg [7:0]  c_pre [0:NB-1];         // ACT → PRE (tRAS) y WRITE → PRE (tWR)
    reg [7:0]  c_act [0:NB-1];         // PRE → ACT (tRP) y ACT → ACT (tRC)
    reg [7:0]  c_glob;                 // tRRD, tRFC y tMRD, comunes a los bancos
    reg [7:0]  c_bus;                  // READ → WRITE: el bus DQ debe quedar libre
    reg        abierto [0:NB-1];
    reg [RW-1:0] fila_ab [0:NB-1];
    reg [CL:0] lectura;                // lecturas en vuelo, una por ciclo de CL
    // petición retenida
    reg               r_val, r_esc;
    reg [RW+BW+CW-1:0] r_dir;
    reg [DW-1:0]      r_dato;
    reg [DW/8-1:0]    r_mas;
    reg               r_act, r_pre;    // la petición retenida ya pidió ACT o PRE

    wire [CW-1:0] col  = r_dir[CW-1:0];
    wire [BW-1:0] bk   = r_dir[CW +: BW];
    wire [RW-1:0] fila = r_dir[CW+BW +: RW];
    wire acierto = abierto[bk] && fila_ab[bk] == fila;

    // condiciones de las órdenes, a partir de los contadores
    reg todo_pre, todo_act, alguno;
    integer i, j;
    always @(*) begin
        todo_pre = 1'b1; todo_act = (c_glob == 0); alguno = 1'b0;
        for (j = 0; j < NB; j = j + 1) begin
            todo_pre = todo_pre && c_pre[j] == 0;
            todo_act = todo_act && c_act[j] == 0;
            alguno   = alguno || abierto[j];
        end
    end
    // autoprecarga: la precarga interna llega 1 ciclo tras READ y TWR tras
    // WRITE, y también debe cumplir tRAS
    wire ap_ok  = ABIERTA ? 1'b1
                : (r_esc ? c_pre[bk] <= TWR : c_pre[bk] <= 1);
    wire col_ok = r_val && acierto && c_rcd[bk] == 0 && ap_ok
                  && (!r_esc || c_bus == 0);
    wire emite_col = estado == S_MARCHA && !ref_pend && col_ok;
    assign pet_listo = estado == S_MARCHA && (!r_val || emite_col);
    assign iniciada  = estado == S_MARCHA;

    always @(posedge clk) begin
        // por defecto: NOP, contadores que bajan y lecturas que avanzan
        sd_cs_n <= 1'b0;
        {sd_ras_n, sd_cas_n, sd_we_n} <= O_NOP;
        sd_dq_oe <= 1'b0;
        sd_dqm   <= {DW/8{1'b0}};
        for (i = 0; i < NB; i = i + 1) begin
            if (c_rcd[i] != 0) c_rcd[i] <= c_rcd[i] - 1'b1;
            if (c_pre[i] != 0) c_pre[i] <= c_pre[i] - 1'b1;
            if (c_act[i] != 0) c_act[i] <= c_act[i] - 1'b1;
        end
        if (c_glob != 0) c_glob <= c_glob - 1'b1;
        if (c_bus != 0)  c_bus  <= c_bus - 1'b1;
        lectura  <= {lectura[CL-1:0], 1'b0};
        lec_val  <= lectura[CL];
        lec_dato <= sd_dq_i;
        // petición retenida: sale con su orden de columna, entra con pet_listo
        if (emite_col) begin
            r_val <= 1'b0;
            if (r_pre)      n_conflicto <= n_conflicto + 1'b1;
            else if (r_act) n_cerrado   <= n_cerrado + 1'b1;
            else            n_acierto   <= n_acierto + 1'b1;
        end
        if (pet_val && pet_listo) begin
            r_val <= 1'b1; r_esc <= pet_esc; r_dir <= pet_dir;
            r_dato <= pet_dato; r_mas <= pet_mas;
            r_act <= 1'b0; r_pre <= 1'b0;
        end
        if (estado == S_MARCHA) n_ciclos <= n_ciclos + 1'b1;
        case (estado)
        S_ESPERA: begin                       // 200 µs con NOP y DQM alto
            sd_dqm <= {DW/8{1'b1}};
            if (espera == TINIT - 1) estado <= S_PALL;
            else espera <= espera + 1'b1;
        end
        S_PALL: begin                         // PRECHARGE de todos los bancos
            {sd_ras_n, sd_cas_n, sd_we_n} <= O_PRE;
            sd_a[10] <= 1'b1;
            for (i = 0; i < NB; i = i + 1) c_act[i] <= T_RP;
            estado <= S_REF1;
        end
        S_REF1, S_REF2:                       // dos AUTO REFRESH
            if (todo_act) begin
                {sd_ras_n, sd_cas_n, sd_we_n} <= O_REF;
                c_glob <= T_RFC;
                estado <= estado + 1'b1;
            end
        S_MRS:                                // modo: CL y ráfaga de 1
            if (todo_act) begin
                {sd_ras_n, sd_cas_n, sd_we_n} <= O_MRS;
                sd_ba <= 0; sd_a <= MODO;
                c_glob <= T_MRD;
                estado <= S_MARCHA;
            end
        default:                              // S_MARCHA
            if (ref_pend) begin
                if (alguno) begin
                    if (todo_pre) begin       // cierra todos los bancos
                        {sd_ras_n, sd_cas_n, sd_we_n} <= O_PRE;
                        sd_a[10] <= 1'b1;
                        for (i = 0; i < NB; i = i + 1) begin
                            abierto[i] <= 1'b0;
                            c_act[i] <= (c_act[i] > T_RP) ? c_act[i] - 1'b1 : T_RP;
                        end
                    end
                end else if (todo_act) begin
                    {sd_ras_n, sd_cas_n, sd_we_n} <= O_REF;
                    c_glob <= T_RFC;
                    ref_pend <= 1'b0;
                end
            end else if (col_ok) begin        // READ o WRITE en la fila abierta
                {sd_ras_n, sd_cas_n, sd_we_n} <= r_esc ? O_WR : O_RD;
                sd_ba <= bk;
                sd_a <= col;
                sd_a[10] <= !ABIERTA;
                if (r_esc) begin
                    sd_dq_o <= r_dato; sd_dq_oe <= 1'b1; sd_dqm <= r_mas;
                    c_pre[bk] <= (c_pre[bk] > T_WR) ? c_pre[bk] - 1'b1 : T_WR;
                end else begin
                    lectura <= {lectura[CL-1:0], 1'b1};
                    c_bus <= CL;
                end
                if (!ABIERTA) begin           // el banco se cierra solo
                    abierto[bk] <= 1'b0;
                    if (r_esc)
                        c_act[bk] <= (c_act[bk] > T_DAL) ? c_act[bk] - 1'b1 : T_DAL;
                    else
                        c_act[bk] <= (c_act[bk] > T_RDA) ? c_act[bk] - 1'b1 : T_RDA;
                end
            end else if (r_val && abierto[bk]) begin   // otra fila: PRECHARGE
                if (c_pre[bk] == 0) begin
                    {sd_ras_n, sd_cas_n, sd_we_n} <= O_PRE;
                    sd_ba <= bk; sd_a[10] <= 1'b0;
                    abierto[bk] <= 1'b0; r_pre <= 1'b1;
                    c_act[bk] <= (c_act[bk] > T_RP) ? c_act[bk] - 1'b1 : T_RP;
                end
            end else if (r_val) begin                  // banco cerrado: ACTIVATE
                if (c_act[bk] == 0 && c_glob == 0) begin
                    {sd_ras_n, sd_cas_n, sd_we_n} <= O_ACT;
                    sd_ba <= bk; sd_a <= fila;
                    abierto[bk] <= 1'b1; fila_ab[bk] <= fila; r_act <= 1'b1;
                    c_rcd[bk] <= T_RCD; c_pre[bk] <= T_RAS; c_act[bk] <= T_RC;
                    c_glob <= (c_glob > T_RRD) ? c_glob - 1'b1 : T_RRD;
                end
            end
        endcase
        // refresco periódico: se pide cada TREFI ciclos exactos
        if (estado == S_MARCHA) begin
            if (cuenta_ref == TREFI - 1) begin
                cuenta_ref <= 0; ref_pend <= 1'b1;
            end else
                cuenta_ref <= cuenta_ref + 1'b1;
        end
        if (rst) begin
            estado <= S_ESPERA; espera <= 0; cuenta_ref <= 0; ref_pend <= 1'b0;
            r_val <= 1'b0; lectura <= 0; lec_val <= 1'b0; c_glob <= 0; c_bus <= 0;
            sd_dq_oe <= 1'b0; sd_ba <= 0; sd_a <= 0; sd_dq_o <= 0;
            n_acierto <= 0; n_cerrado <= 0; n_conflicto <= 0; n_ciclos <= 0;
            r_act <= 1'b0; r_pre <= 1'b0;
            for (i = 0; i < NB; i = i + 1) begin
                abierto[i] <= 1'b0; c_rcd[i] <= 0; c_pre[i] <= 0; c_act[i] <= 0;
            end
        end
    end
endmodule
