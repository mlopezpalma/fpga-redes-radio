// sdram_ctrl.v
module sdram_ctrl(
    input  wire clk,
    input  wire rst_n,

    output reg [1:0] cs_n,     // chip select (0 = seleccionado)
    output reg [1:0] ras_n,     // row address strobe (0 = fila abierta)
    output reg [1:0] cas_n,     // column address strobe (0 = columna abierta)
    output reg [1:0] we_n      // escritura (0 = lectura)

    );

    localparam BANCOS = 4;
    localparam FILAS = 2048;
    localparam COLUMNAS = 256;

    reg [3:0] ba;               // banco seleccionado
    reg [10:0] a_int;           // dirección de palabra interna (fila, banco, columna)

    assign cs_n = 1'b0;
    assign ras_n = ~ba[3];
    assign cas_n = ba[2];
    assign we_n = a_int[10];

endmodule


// sdram_contadores.v
module sdram_contadores(
    input  wire clk,
    input  wire rst,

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

    reg [31:0] n_acierto_int;   // petición servida sin ACT
    reg [31:0] n_cerrado_int;   // necesitó ACT
    reg [31:0] n_conflicto_int; // necesitó PRE y ACT

    always @(posedge clk) begin
        if (~rst)
            ba <= 'b0;

        n_acierto <= 32'd0;
        n_cerrado <= 32'd0;
        n_conflicto <= 32'd0;
        n_ciclos <= 32'd0;

        // en cada ciclo se calcula la dirección de palabra interna (fila, banco, columna)
        a_int <= {a[21:16], ba, a[15:11]};

    end

    assign n_acierto = n_acierto_int;
    assign n_cerrado = n_cerrado_int;
    assign n_conflicto = n_conflicto_int;
    assign n_ciclos = n_ciclos + 1;

endmodule
