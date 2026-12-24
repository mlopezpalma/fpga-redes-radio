// 20-e10-esclavo-axi-solapado (ejercicio 10): 20a con la AR siguiente aceptada
// en el ciclo del último dato de R; la cabecera baja de c = 2 a c = 1.
// Memoria de PAL palabras de DW bits con un esclavo AXI4.
// Ráfagas FIXED, INCR y WRAP de 1 a 256 datos, tamaños de 1 byte hasta DW/8,
// WSTRB por byte e ID de vuelta. Una escritura y una lectura pueden ir a la
// vez (una de cada); dentro de cada sentido, una transacción tras otra.
// SLVERR en cada dato fuera de la memoria, con AxBURST reservado (11) o con
// AxSIZE mayor que el bus. La lectura sale de un registro de BRAM: el dato
// k+1 se lee en el ciclo en que el k pasa (o mientras RVALID está bajo).
module axi_mem_solapado #(
    parameter DW  = 32,              // ancho del dato
    parameter AW  = 16,              // ancho de la dirección (bytes)
    parameter IDW = 4,               // ancho del ID
    parameter PAL = 256              // palabras de memoria (potencia de 2)
) (
    input  wire           clk,
    input  wire           rst,       // síncrono, activo a nivel alto
    // canal AW
    input  wire [IDW-1:0] awid,
    input  wire [AW-1:0]  awaddr,
    input  wire [7:0]     awlen,     // datos de la ráfaga menos uno
    input  wire [2:0]     awsize,    // bytes por dato = 2^awsize
    input  wire [1:0]     awburst,   // 00 FIXED, 01 INCR, 10 WRAP
    input  wire           awvalid,
    output wire           awready,
    // canal W
    input  wire [DW-1:0]  wdata,
    input  wire [DW/8-1:0] wstrb,
    input  wire           wlast,
    input  wire           wvalid,
    output wire           wready,
    // canal B
    output reg  [IDW-1:0] bid,
    output reg  [1:0]     bresp,
    output wire           bvalid,
    input  wire           bready,
    // canal AR
    input  wire [IDW-1:0] arid,
    input  wire [AW-1:0]  araddr,
    input  wire [7:0]     arlen,
    input  wire [2:0]     arsize,
    input  wire [1:0]     arburst,
    input  wire           arvalid,
    output wire           arready,
    // canal R
    output reg  [IDW-1:0] rid,
    output wire [DW-1:0]  rdata,
    output reg  [1:0]     rresp,
    output reg            rlast,
    output reg            rvalid,
    input  wire           rready
);
    localparam NB = DW / 8;                    // bytes por palabra
    localparam LB = $clog2(NB);                // bits de byte dentro de la palabra
    localparam MB = $clog2(PAL) + LB;          // bits de byte de la memoria
    localparam [1:0] OKAY = 2'b00, SLVERR = 2'b10;

    reg [DW-1:0] mem [0:PAL-1];

    // dirección del dato siguiente: ecuación eq:direccion del capítulo
    function [AW-1:0] siguiente;
        input [AW-1:0] a;
        input [7:0]    len;
        input [2:0]    size;
        input [1:0]    burst;
        reg   [AW-1:0] nb, alin, mask;
        begin
            nb   = {{(AW-1){1'b0}}, 1'b1} << size;
            alin = a & ~(nb - 1'b1);
            mask = ({{(AW-8){1'b0}}, len} << size) | (nb - 1'b1);
            case (burst)
                2'b00:   siguiente = a;                                 // FIXED
                2'b10:   siguiente = (a & ~mask) | ((alin + nb) & mask);  // WRAP
                default: siguiente = alin + nb;                         // INCR
            endcase
        end
    endfunction

    // fuera de la memoria: algún bit por encima de MB
    function fuera;
        input [AW-1:0] a;
        begin
            fuera = |(a >> MB);
        end
    endfunction

    // ---------------------------------------------------------- escritura
    localparam [1:0] W_LIBRE = 2'd0, W_DATOS = 2'd1, W_RESP = 2'd2;
    reg [1:0]    w_est;
    reg [AW-1:0] w_dir;
    reg [7:0]    w_len, w_cnt;               // longitud y datos que faltan - 1
    reg [2:0]    w_size;
    reg [1:0]    w_burst;
    reg          w_mal;                      // AWBURST o AWSIZE no válidos
    reg          w_err;                      // algún dato con error

    assign awready = (w_est == W_LIBRE);
    assign wready  = (w_est == W_DATOS);
    assign bvalid  = (w_est == W_RESP);

    wire w_pasa  = wvalid & wready;
    wire w_falla = w_mal | fuera(w_dir) | (wlast != (w_cnt == 8'd0));
    wire [MB-LB-1:0] w_idx = w_dir[MB-1:LB];

    always @(posedge clk) begin
        if (rst) begin
            w_est <= W_LIBRE;
            bresp <= OKAY;
            bid   <= {IDW{1'b0}};
        end else begin
            case (w_est)
                W_LIBRE: if (awvalid) begin
                    w_est   <= W_DATOS;
                    w_dir   <= awaddr;
                    w_len   <= awlen;
                    w_cnt   <= awlen;
                    w_size  <= awsize;
                    w_burst <= awburst;
                    w_mal   <= (awburst == 2'b11) | (awsize > LB);
                    w_err   <= 1'b0;
                    bid     <= awid;
                end
                W_DATOS: if (w_pasa) begin
                    w_dir <= siguiente(w_dir, w_len, w_size, w_burst);
                    w_cnt <= w_cnt - 8'd1;
                    if (w_cnt == 8'd0) begin
                        w_est <= W_RESP;
                        bresp <= (w_err | w_falla) ? SLVERR : OKAY;
                    end else
                        w_err <= w_err | w_falla;
                end
                default: if (bready) w_est <= W_LIBRE;
            endcase
        end
    end

    // puerto de escritura de la BRAM, con un habilitador por byte
    integer i;
    always @(posedge clk) begin
        if (w_pasa && !w_mal && !fuera(w_dir))
            for (i = 0; i < NB; i = i + 1)
                if (wstrb[i]) mem[w_idx][8*i +: 8] <= wdata[8*i +: 8];
    end

    // ------------------------------------------------------------ lectura
    reg          r_ocup;                     // hay una ráfaga en curso
    reg          r_pend;                     // quedan datos por leer
    reg [AW-1:0] r_dir;
    reg [7:0]    r_len, r_cnt;
    reg [2:0]    r_size;
    reg [1:0]    r_burst;
    reg          r_mal;
    reg [DW-1:0] r_q;                        // registro de salida de la BRAM
    reg          r_cero;                     // el dato leído es un error

    // la AR siguiente entra también en el ciclo en que pasa el último dato
    wire r_fin = rvalid & rready & rlast;
    assign arready = ~r_ocup | r_fin;
    assign rdata   = r_cero ? {DW{1'b0}} : r_q;

    wire r_avanza = ~rvalid | rready;        // el registro de R queda libre
    wire r_lee    = r_ocup & r_pend & r_avanza;
    wire r_falla  = r_mal | fuera(r_dir);
    wire [MB-LB-1:0] r_idx = r_dir[MB-1:LB];

    always @(posedge clk) begin
        if (rst) begin
            r_ocup <= 1'b0;
            r_pend <= 1'b0;
            rvalid <= 1'b0;
            rlast  <= 1'b0;
            rresp  <= OKAY;
            rid    <= {IDW{1'b0}};
            r_cero <= 1'b0;
        end else if (arvalid && arready) begin
            rvalid  <= 1'b0;             // el último dato pasa en este flanco
            rlast   <= 1'b0;
            r_ocup  <= 1'b1;
            r_pend  <= 1'b1;
            r_dir   <= araddr;
            r_len   <= arlen;
            r_cnt   <= arlen;
            r_size  <= arsize;
            r_burst <= arburst;
            r_mal   <= (arburst == 2'b11) | (arsize > LB);
            rid     <= arid;
        end else if (r_ocup && r_avanza) begin
            if (r_pend) begin                // sale el dato siguiente
                rvalid <= 1'b1;
                rlast  <= (r_cnt == 8'd0);
                rresp  <= r_falla ? SLVERR : OKAY;
                r_cero <= r_falla;
                r_dir  <= siguiente(r_dir, r_len, r_size, r_burst);
                r_cnt  <= r_cnt - 8'd1;
                r_pend <= (r_cnt != 8'd0);
            end else begin                   // el último ya ha pasado
                rvalid <= 1'b0;
                rlast  <= 1'b0;
                r_ocup <= 1'b0;
            end
        end
    end

    // puerto de lectura de la BRAM: síncrono y con habilitación
    always @(posedge clk) begin
        if (r_lee) r_q <= mem[r_idx];
    end
endmodule
