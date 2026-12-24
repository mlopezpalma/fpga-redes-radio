// 22-e10-dos-canales: registros de 22a con CTRL[3] = DOS.
// 8 registros (32 bytes). AW y W en cualquier orden; lectura registrada;
// SLVERR fuera del mapa. Los puertos s_axi_lite_* dejan que el empaquetador
// de Vivado infiera la interfaz S_AXI_LITE por el nombre.
module captura_regs (
    input  wire        clk,
    input  wire        rst,                // síncrono, alto
    input  wire [4:0]  s_axi_lite_awaddr,
    input  wire        s_axi_lite_awvalid,
    output wire        s_axi_lite_awready,
    input  wire [31:0] s_axi_lite_wdata,
    input  wire [3:0]  s_axi_lite_wstrb,
    input  wire        s_axi_lite_wvalid,
    output wire        s_axi_lite_wready,
    output reg  [1:0]  s_axi_lite_bresp,
    output reg         s_axi_lite_bvalid,
    input  wire        s_axi_lite_bready,
    input  wire [4:0]  s_axi_lite_araddr,
    input  wire        s_axi_lite_arvalid,
    output wire        s_axi_lite_arready,
    output reg  [31:0] s_axi_lite_rdata,
    output reg  [1:0]  s_axi_lite_rresp,
    output reg         s_axi_lite_rvalid,
    input  wire        s_axi_lite_rready,
    output reg         en,                 // CTRL[0]
    output reg         patron,             // CTRL[1]: contador en vez del ADC
    output reg         irq_en,             // CTRL[2]
    output reg         dos,                // CTRL[3]: dos canales
    output reg  [7:0]  divisor,            // SCLK: f/(2·DIVISOR)
    output reg  [23:0] periodo,            // ciclos entre conversiones
    output reg  [15:0] longitud,           // muestras por trama (TLAST)
    input  wire        perdida_set,        // el núcleo pierde una muestra
    output reg         perdida,            // ESTADO[0], se borra con un 1
    input  wire [31:0] muestras,
    input  wire [31:0] perdidas
);
    localparam OKAY = 2'b00, SLVERR = 2'b10;
    localparam [31:0] ID = 32'h22A0_0100;
    // ---- escritura: se guardan AW y W; con los dos, se escribe
    reg        aw_ok, w_ok;
    reg [2:0]  aw_reg;
    reg [31:0] w_dato;
    reg [3:0]  w_strb;
    assign s_axi_lite_awready = ~aw_ok & ~s_axi_lite_bvalid;
    assign s_axi_lite_wready  = ~w_ok  & ~s_axi_lite_bvalid;
    wire escribe = aw_ok & w_ok & ~s_axi_lite_bvalid;
    wire [31:0] m  = {{8{w_strb[3]}}, {8{w_strb[2]}},
                      {8{w_strb[1]}}, {8{w_strb[0]}}};
    wire [31:0] wm = w_dato & m;
    always @(posedge clk) begin
        if (rst) begin
            aw_ok <= 1'b0; w_ok <= 1'b0;
            s_axi_lite_bvalid <= 1'b0; s_axi_lite_bresp <= OKAY;
            en <= 1'b0; patron <= 1'b0; irq_en <= 1'b0; dos <= 1'b0;
            divisor <= 8'd4; periodo <= 24'd1000; longitud <= 16'd256;
            perdida <= 1'b0;
        end else begin
            if (s_axi_lite_awvalid & s_axi_lite_awready) begin
                aw_ok <= 1'b1; aw_reg <= s_axi_lite_awaddr[4:2];
            end
            if (s_axi_lite_wvalid & s_axi_lite_wready) begin
                w_ok <= 1'b1; w_dato <= s_axi_lite_wdata;
                w_strb <= s_axi_lite_wstrb;
            end
            if (escribe) begin
                aw_ok <= 1'b0; w_ok <= 1'b0;
                s_axi_lite_bvalid <= 1'b1; s_axi_lite_bresp <= OKAY;
                case (aw_reg)
                    3'd1: begin                          // CTRL
                        en     <= (en     & ~m[0]) | wm[0];
                        patron <= (patron & ~m[1]) | wm[1];
                        irq_en <= (irq_en & ~m[2]) | wm[2];
                        dos    <= (dos    & ~m[3]) | wm[3];
                    end
                    3'd2: divisor  <= (divisor  & ~m[7:0])  | wm[7:0];
                    3'd3: periodo  <= (periodo  & ~m[23:0]) | wm[23:0];
                    3'd4: longitud <= (longitud & ~m[15:0]) | wm[15:0];
                    3'd5: perdida  <= perdida & ~wm[0];  // ESTADO, w1c
                    default: ;                           // ID y contadores
                endcase
            end else if (s_axi_lite_bvalid & s_axi_lite_bready) begin
                s_axi_lite_bvalid <= 1'b0;
            end
            if (perdida_set) perdida <= 1'b1;            // gana al borrado
        end
    end

    // ---- lectura: AR se acepta si R está libre; dato en el flanco
    assign s_axi_lite_arready = ~s_axi_lite_rvalid;
    always @(posedge clk) begin
        if (rst) begin
            s_axi_lite_rvalid <= 1'b0; s_axi_lite_rdata <= 32'd0;
            s_axi_lite_rresp <= OKAY;
        end else if (s_axi_lite_arvalid & s_axi_lite_arready) begin
            s_axi_lite_rvalid <= 1'b1; s_axi_lite_rresp <= OKAY;
            case (s_axi_lite_araddr[4:2])
                3'd0: s_axi_lite_rdata <= ID;
                3'd1: s_axi_lite_rdata <= {28'd0, dos, irq_en, patron, en};
                3'd2: s_axi_lite_rdata <= {24'd0, divisor};
                3'd3: s_axi_lite_rdata <= {8'd0, periodo};
                3'd4: s_axi_lite_rdata <= {16'd0, longitud};
                3'd5: s_axi_lite_rdata <= {31'd0, perdida};
                3'd6: s_axi_lite_rdata <= muestras;
                default: s_axi_lite_rdata <= perdidas;
            endcase
        end else if (s_axi_lite_rready) begin
            s_axi_lite_rvalid <= 1'b0;
        end
    end
endmodule
