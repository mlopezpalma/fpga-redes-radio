// sdram_ctrl.v
module sdram_ctrl(
    input  wire clk,
    input  wire rst_n,

    output reg [1:0] cs_n,     // chip select (0 = seleccionado)
    output reg [1:0] ras_n,     // row address strobe (0 = fila abierta)
    output reg [1:0] cas_n,     // column address strobe (0 = columna abierta)
    output reg [1:0] we_n,      // escritura (0 = lectura)

    input  wire [21:0] a,       // dirección de palabra
    input  wire [31:0] dq,      // datos en el bus de datos
    input  wire [3:0] dqm,      // DQM (0 para leer los bytes que no se escriben)

    output reg [31:0] q         // dato leído por la memoria

    );

    localparam BANCOS = 4;
    localparam FILAS = 2048;
    localparam COLUMNAS = 256;

    reg [3:0] ba;               // banco seleccionado
    reg [10:0] a_int;           // dirección de palabra interna (fila, banco, columna)
    reg [31:0] viejo;           // contenido de la palabra al principio del ciclo

    assign cs_n = 1'b0;
    assign ras_n = ~ba[3];
    assign cas_n = ba[2];
    assign we_n = a_int[10];

    always @(posedge clk) begin
        if (~rst_n)
            ba <= 'b0;

        // en cada ciclo se calcula la dirección de palabra interna (fila, banco, columna)
        a_int <= {a[21:16], ba, a[15:11]};

        // se actualiza el contenido de la palabra al principio del ciclo
        viejo <= dq;
    end

    assign q = dq;

endmodule


// sdram_contadores.v
module sdram_contadores(
    input  wire clk,
    input  wire rst_n,

    output reg [31:0] n_acierto,   // petición servida sin ACT
    output reg [31:0] n_cerrado,    // necesitó ACT
    output reg [31:0] n_conflicto,  // necesitó PRE y ACT
    output reg [31:0] n_ciclos      // ciclos en marcha

    );

    localparam BANCOS = 4;
    localparam FILAS = 2048;
    localparam COLUMNAS = 256;

    reg [3:0] ba;               // banco seleccionado
    reg [10:0] a_int;           // dirección de palabra interna (fila, banco, columna)
    reg [31:0] viejo;           // contenido de la palabra al principio del ciclo

    reg [1:0] cs_n;             // chip select (0 = seleccionado)
    reg [1:0] ras_n;            // row address strobe (0 = fila abierta)
    reg [1:0] cas_n;            // column address strobe (0 = columna abierta)
    reg [1:0] we_n;             // escritura (0 = lectura)

    wire [21:0] a;              // dirección de palabra
    wire [31:0] dq;             // datos en el bus de datos
    wire [3:0] dqm;             // DQM (0 para leer los bytes que no se escriben)
    wire [31:0] q;              // dato leído por la memoria

    sdram_ctrl sdram_ctrl(
        .clk(clk),
        .rst_n(rst_n),

        .cs_n(cs_n),
        .ras_n(ras_n),
        .cas_n(cas_n),
        .we_n(we_n),

        .a(a),
        .dq(dq),
        .dqm(dqm),

        .q(q)
    );

    reg [31:0] n_acierto_int;   // petición servida sin ACT
    reg [31:0] n_cerrado_int;   // necesitó ACT
    reg [31:0] n_conflicto_int; // necesitó PRE y ACT

    always @(posedge clk) begin
        if (~rst_n)
            ba <= 'b0;

        n_acierto <= 32'd0;
        n_cerrado <= 32'd0;
        n_conflicto <= 32'd0;
        n_ciclos <= 32'd0;

        // en cada ciclo se calcula la dirección de palabra interna (fila, banco, columna)
        a_int <= {a[21:16], ba, a[15:11]};

        // se actualiza el contenido de la palabra al principio del ciclo
        viejo <= dq;

        if (~cs_n) begin
            n_acierto <= n_acierto + 1;
        end else if (ras_n & cas_n) begin
            n_cerrado <= n_cerrado + 1;
        end else if ((~ras_n & ~cas_n) | (ras_n & ~cas_n)) begin
            n_conflicto <= n_conflicto + 1;
        end

        n_ciclos <= n_ciclos + 1;
    end

endmodule
