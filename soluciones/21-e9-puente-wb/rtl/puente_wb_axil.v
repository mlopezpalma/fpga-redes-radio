// 21-e9: puente de un esclavo Wishbone B4 clásico a un maestro AXI4-Lite.
// Una transacción cada vez: STB lanza AW y W (escritura) o AR (lectura);
// B o R dan el ACK, o ERR si la respuesta es SLVERR. BREADY y RREADY a 1.
module puente_wb_axil (
    input  wire        clk,
    input  wire        rst,
    // esclavo Wishbone (direcciones en bytes)
    input  wire        wb_cyc_i,
    input  wire        wb_stb_i,
    input  wire        wb_we_i,
    input  wire [5:0]  wb_adr_i,
    input  wire [3:0]  wb_sel_i,
    input  wire [31:0] wb_dat_i,
    output reg  [31:0] wb_dat_o,
    output reg         wb_ack_o,
    output reg         wb_err_o,
    // maestro AXI4-Lite
    output reg  [5:0]  m_awaddr,
    output reg         m_awvalid,
    input  wire        m_awready,
    output reg  [31:0] m_wdata,
    output reg  [3:0]  m_wstrb,
    output reg         m_wvalid,
    input  wire        m_wready,
    input  wire [1:0]  m_bresp,
    input  wire        m_bvalid,
    output wire        m_bready,
    output reg  [5:0]  m_araddr,
    output reg         m_arvalid,
    input  wire        m_arready,
    input  wire [31:0] m_rdata,
    input  wire [1:0]  m_rresp,
    input  wire        m_rvalid,
    output wire        m_rready
);
    localparam LIBRE = 2'd0, ESPERA = 2'd1, FIN = 2'd2;
    reg [1:0] estado;
    assign m_bready = 1'b1;
    assign m_rready = 1'b1;

    always @(posedge clk) begin
        if (rst) begin
            estado <= LIBRE;
            m_awvalid <= 1'b0; m_wvalid <= 1'b0; m_arvalid <= 1'b0;
            wb_ack_o <= 1'b0; wb_err_o <= 1'b0; wb_dat_o <= 32'd0;
        end else case (estado)
            LIBRE: if (wb_cyc_i & wb_stb_i) begin
                m_awaddr <= wb_adr_i; m_araddr <= wb_adr_i;
                m_wdata <= wb_dat_i; m_wstrb <= wb_sel_i;
                m_awvalid <= wb_we_i; m_wvalid <= wb_we_i;
                m_arvalid <= ~wb_we_i;
                estado <= ESPERA;
            end
            ESPERA: begin
                if (m_awready) m_awvalid <= 1'b0;
                if (m_wready)  m_wvalid  <= 1'b0;
                if (m_arready) m_arvalid <= 1'b0;
                if (m_bvalid | m_rvalid) begin
                    wb_dat_o <= m_rdata;
                    wb_ack_o <= ~(m_bvalid ? m_bresp[1] : m_rresp[1]);
                    wb_err_o <=  (m_bvalid ? m_bresp[1] : m_rresp[1]);
                    estado <= FIN;
                end
            end
            default: begin              // FIN: un ciclo de ACK o ERR
                wb_ack_o <= 1'b0; wb_err_o <= 1'b0;
                estado <= LIBRE;
            end
        endcase
    end
endmodule
