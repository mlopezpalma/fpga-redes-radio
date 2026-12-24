// Ejercicio 13.9: 13a con un contador de ciclos de solo lectura en 0x1C.
// Mapa (desplazamiento en bytes):
//   0x00 ID   solo lectura, 0x13A00100
//   0x04 CTRL escritura: bit 0 acumula A*B en ACC, bit 1 borra ACC y N
//   0x08 A    lectura y escritura (se usan los 16 bits bajos, con signo)
//   0x0C B    lectura y escritura (ídem)
//   0x10 PROD solo lectura: A[15:0]*B[15:0] con signo, 32 bits
//   0x14 ACC  solo lectura: suma de los productos, 32 bits (da la vuelta)
//   0x18 N    solo lectura: número de acumulaciones
//   0x1C CICLOS solo lectura: ciclos desde el reset (escribir: SLVERR)
module axi_lite_ciclos #(
    parameter AW = 5                       // bits de dirección (8 registros)
) (
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi, ASSOCIATED_RESET rst" *)
    input  wire          clk,
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_HIGH" *)
    input  wire          rst,              // síncrono, activo a nivel alto
    // canal de dirección de escritura (AW)
    input  wire [AW-1:0] s_axi_awaddr,
    input  wire          s_axi_awvalid,
    output wire          s_axi_awready,
    // canal de datos de escritura (W)
    input  wire [31:0]   s_axi_wdata,
    input  wire [3:0]    s_axi_wstrb,
    input  wire          s_axi_wvalid,
    output wire          s_axi_wready,
    // canal de respuesta de escritura (B)
    output reg  [1:0]    s_axi_bresp,
    output reg           s_axi_bvalid,
    input  wire          s_axi_bready,
    // canal de dirección de lectura (AR)
    input  wire [AW-1:0] s_axi_araddr,
    input  wire          s_axi_arvalid,
    output wire          s_axi_arready,
    // canal de datos de lectura (R)
    output reg  [31:0]   s_axi_rdata,
    output reg  [1:0]    s_axi_rresp,
    output reg           s_axi_rvalid,
    input  wire          s_axi_rready
);
    localparam OKAY = 2'b00, SLVERR = 2'b10;
    localparam [31:0] ID = 32'h13A0_0100;

    // ---- escritura: AW y W llegan en cualquier orden; cada uno se guarda
    reg          aw_ok, w_ok;
    reg [AW-3:0] aw_reg;                   // número de registro (dir / 4)
    reg [31:0]   w_dato;
    reg [3:0]    w_strb;
    assign s_axi_awready = ~aw_ok & ~s_axi_bvalid;
    assign s_axi_wready  = ~w_ok  & ~s_axi_bvalid;

    reg  [31:0] a, b, acc, n, ciclos;
    wire signed [31:0] prod = $signed(a[15:0]) * $signed(b[15:0]);
    // máscara de bytes: cada bit de wstrb habilita 8 bits del registro
    wire [31:0] m = {{8{w_strb[3]}}, {8{w_strb[2]}},
                     {8{w_strb[1]}}, {8{w_strb[0]}}};
    wire escribe = aw_ok & w_ok & ~s_axi_bvalid;

    always @(posedge clk) begin
        if (rst) begin
            aw_ok <= 1'b0; w_ok <= 1'b0; s_axi_bvalid <= 1'b0;
            s_axi_bresp <= OKAY;
            a <= 0; b <= 0; acc <= 0; n <= 0; ciclos <= 0;
        end else begin
            ciclos <= ciclos + 1;
            if (s_axi_awvalid & s_axi_awready) begin
                aw_ok  <= 1'b1;
                aw_reg <= s_axi_awaddr[AW-1:2];
            end
            if (s_axi_wvalid & s_axi_wready) begin
                w_ok   <= 1'b1;
                w_dato <= s_axi_wdata;
                w_strb <= s_axi_wstrb;
            end
            if (escribe) begin                 // las dos mitades ya están
                aw_ok <= 1'b0;
                w_ok  <= 1'b0;
                s_axi_bvalid <= 1'b1;
                s_axi_bresp  <= OKAY;
                case (aw_reg)
                    3'd1: if (w_strb[0]) begin
                              if (w_dato[1]) begin
                                  acc <= 0; n <= 0;
                              end else if (w_dato[0]) begin
                                  acc <= acc + prod; n <= n + 1;
                              end
                          end
                    3'd2: a <= (a & ~m) | (w_dato & m);
                    3'd3: b <= (b & ~m) | (w_dato & m);
                    3'd7: s_axi_bresp <= SLVERR;
                    default: ;                     // solo lectura: se ignora
                endcase
            end else if (s_axi_bvalid & s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end

    // ---- lectura: un registro de salida; AR se acepta si R está libre
    assign s_axi_arready = ~s_axi_rvalid;
    always @(posedge clk) begin
        if (rst) begin
            s_axi_rvalid <= 1'b0;
            s_axi_rdata  <= 0;
            s_axi_rresp  <= OKAY;
        end else if (s_axi_arvalid & s_axi_arready) begin
            s_axi_rvalid <= 1'b1;
            s_axi_rresp  <= OKAY;
            case (s_axi_araddr[AW-1:2])
                3'd0: s_axi_rdata <= ID;
                3'd1: s_axi_rdata <= 0;
                3'd2: s_axi_rdata <= a;
                3'd3: s_axi_rdata <= b;
                3'd4: s_axi_rdata <= prod;
                3'd5: s_axi_rdata <= acc;
                3'd6: s_axi_rdata <= n;
                3'd7: s_axi_rdata <= ciclos;
                default: begin
                    s_axi_rdata <= 0;
                    s_axi_rresp <= SLVERR;
                end
            endcase
        end else if (s_axi_rready) begin
            s_axi_rvalid <= 1'b0;
        end
    end
endmodule
