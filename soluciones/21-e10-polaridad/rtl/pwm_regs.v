// GENERADO por genera.py desde registros.yaml: no editar a mano.
// Registros de pwm: esclavo AXI4-Lite de 32 bits, 64 bytes.
// AW y W en cualquier orden; lectura registrada; SLVERR fuera
// del mapa.
module pwm_regs (
    input  wire          clk,
    input  wire          rst,              // síncrono, alto
    input  wire [5:0]    s_axi_awaddr,
    input  wire          s_axi_awvalid,
    output wire          s_axi_awready,
    input  wire [31:0]   s_axi_wdata,
    input  wire [3:0]    s_axi_wstrb,
    input  wire          s_axi_wvalid,
    output wire          s_axi_wready,
    output reg  [1:0]    s_axi_bresp,
    output reg           s_axi_bvalid,
    input  wire          s_axi_bready,
    input  wire [5:0]    s_axi_araddr,
    input  wire          s_axi_arvalid,
    output wire          s_axi_arready,
    output reg  [31:0]   s_axi_rdata,
    output reg  [1:0]    s_axi_rresp,
    output reg           s_axi_rvalid,
    input  wire          s_axi_rready,
    // campos: rw salen, ro entran, w1c entran como _set y salen
    output reg  ctrl_en,
    output reg  ctrl_irq_en,
    output reg  [7:0] ctrl_presc,
    output reg  [3:0] ctrl_pol,
    input  wire estado_fin_set,
    output reg  estado_fin,
    output reg  [15:0] periodo,
    input  wire [15:0] cuenta,
    output reg  [15:0] cmp0,
    output reg  [15:0] cmp1,
    output reg  [15:0] cmp2,
    output reg  [15:0] cmp3
);
    localparam OKAY = 2'b00, SLVERR = 2'b10;
    // ---- escritura: se guardan AW y W; con los dos, se escribe
    reg          aw_ok, w_ok;
    reg [3:0]    aw_reg;              // número de registro
    reg [31:0]   w_dato;
    reg [3:0]    w_strb;
    assign s_axi_awready = ~aw_ok & ~s_axi_bvalid;
    assign s_axi_wready  = ~w_ok  & ~s_axi_bvalid;
    wire escribe = aw_ok & w_ok & ~s_axi_bvalid;
    wire [31:0] m = {{8{w_strb[3]}}, {8{w_strb[2]}},
                     {8{w_strb[1]}}, {8{w_strb[0]}}};
    // dato nuevo de cada byte habilitado, y bits que borra un w1c
    wire [31:0] wm = w_dato & m;
    always @(posedge clk) begin
        if (rst) begin
            aw_ok <= 1'b0; w_ok <= 1'b0;
            s_axi_bvalid <= 1'b0; s_axi_bresp <= OKAY;
            ctrl_en <= 1'd0;
            ctrl_irq_en <= 1'd0;
            ctrl_presc <= 8'd0;
            ctrl_pol <= 4'd0;
            estado_fin <= 1'd0;
            periodo <= 16'd65535;
            cmp0 <= 16'd0;
            cmp1 <= 16'd0;
            cmp2 <= 16'd0;
            cmp3 <= 16'd0;
        end else begin
            if (s_axi_awvalid & s_axi_awready) begin
                aw_ok <= 1'b1; aw_reg <= s_axi_awaddr[5:2];
            end
            if (s_axi_wvalid & s_axi_wready) begin
                w_ok <= 1'b1; w_dato <= s_axi_wdata;
                w_strb <= s_axi_wstrb;
            end
            if (escribe) begin
                aw_ok <= 1'b0; w_ok <= 1'b0;
                s_axi_bvalid <= 1'b1; s_axi_bresp <= OKAY;
                case (aw_reg)
                    4'd0: ;   // ID: no se escribe
                    4'd1: begin   // CTRL
                        ctrl_en <= (ctrl_en & ~m[0]) | wm[0];
                        ctrl_irq_en <= (ctrl_irq_en & ~m[1]) | wm[1];
                        ctrl_presc <= (ctrl_presc & ~m[15:8]) | wm[15:8];
                        ctrl_pol <= (ctrl_pol & ~m[19:16]) | wm[19:16];
                    end
                    4'd2: begin   // ESTADO
                        estado_fin <= estado_fin & ~wm[0];
                    end
                    4'd3: begin   // PERIODO
                        periodo <= (periodo & ~m[15:0]) | wm[15:0];
                    end
                    4'd4: ;   // CUENTA: no se escribe
                    4'd5: begin   // CMP0
                        cmp0 <= (cmp0 & ~m[15:0]) | wm[15:0];
                    end
                    4'd6: begin   // CMP1
                        cmp1 <= (cmp1 & ~m[15:0]) | wm[15:0];
                    end
                    4'd7: begin   // CMP2
                        cmp2 <= (cmp2 & ~m[15:0]) | wm[15:0];
                    end
                    4'd8: begin   // CMP3
                        cmp3 <= (cmp3 & ~m[15:0]) | wm[15:0];
                    end
                    default: s_axi_bresp <= SLVERR;
                endcase
            end else if (s_axi_bvalid & s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
            // el núcleo pone a 1 después: gana a un borrado simultáneo
            if (estado_fin_set) estado_fin <= 1'b1;
        end
    end

    // ---- lectura: AR se acepta si R está libre; dato en el flanco
    assign s_axi_arready = ~s_axi_rvalid;
    always @(posedge clk) begin
        if (rst) begin
            s_axi_rvalid <= 1'b0; s_axi_rdata <= 0;
            s_axi_rresp <= OKAY;
        end else if (s_axi_arvalid & s_axi_arready) begin
            s_axi_rvalid <= 1'b1; s_axi_rresp <= OKAY;
            case (s_axi_araddr[5:2])
                4'd0: s_axi_rdata <= 32'h21A00100;
                4'd1: s_axi_rdata <= {
                    12'd0, ctrl_pol, ctrl_presc, 6'd0, ctrl_irq_en, ctrl_en};
                4'd2: s_axi_rdata <= {31'd0, estado_fin};
                4'd3: s_axi_rdata <= {16'd0, periodo};
                4'd4: s_axi_rdata <= {16'd0, cuenta};
                4'd5: s_axi_rdata <= {16'd0, cmp0};
                4'd6: s_axi_rdata <= {16'd0, cmp1};
                4'd7: s_axi_rdata <= {16'd0, cmp2};
                4'd8: s_axi_rdata <= {16'd0, cmp3};
                default: begin
                    s_axi_rdata <= 0; s_axi_rresp <= SLVERR;
                end
            endcase
        end else if (s_axi_rready) begin
            s_axi_rvalid <= 1'b0;
        end
    end
endmodule
