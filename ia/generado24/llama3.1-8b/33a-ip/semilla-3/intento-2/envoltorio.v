// Módulo principal: envoltorio sobel_axi
module sobel_axi(
    input  wire        aclk,
    input  wire        aresetn,

    // Interfaz AXI4-Lite
    output reg [31:0] s_axi_awaddr,
    output reg         s_axi_awvalid,
    input  wire        s_axi_awready,
    output reg [31:0] s_axi_wdata,
    output reg [3:0]  s_axi_wstrb,
    output reg         s_axi_wlast,
    input  wire        s_axi_wvalid,
    input  wire        s_axi_bvalid,
    output reg [31:0] s_axi_araddr,
    output reg         s_axi_arvalid,
    input  wire        s_axi_rready,

    // Interfaz AXI4-Stream
    input  wire        s_axis_x_tvalid,
    input  wire [7:0]  s_axis_x_tdata,
    input  wire        s_axis_x_tuser,
    output reg         s_axis_y_tvalid,
    output reg [7:0]   s_axis_y_tdata,
    output reg         s_axis_y_tlast,

    // Estado y registro de control
    output reg [31:0] CTRL.EN,
    output reg [31:0] CTRL.IRQ_EN,
    input  wire        ESTADO.FIN,
    output reg [31:0] CUENTA.VALOR,

    // Interfaz con el núcleo Sobel
    output wire [7:0] pix_e[2],
    output wire [7:0] pix_s[2],

    // FIFO de salida
    input  wire        fifo_full,
    input  wire [15:0] fifo_data,

    // Interfaz con el núcleo Avalon-MM
    output reg [31:0] avalon_addr,
    output reg [3:0]  avalon_wdata,
    output reg         avalon_wstrb,
    output reg         avalon_wvalid,
    input  wire        avalon_rready,

    // Interfaz con el núcleo Avalon-ST
    output reg [31:0] avalon_addr_st,
    output reg [3:0]  avalon_wdata_st,
    output reg         avalon_wstrb_st,
    output reg         avalon_wvalid_st,
    input  wire        avalon_rready_st,

    // Interfaz con el núcleo Wishbone
    output reg [31:0] wb_addr,
    output reg [3:0]  wb_wdata,
    output reg         wb_wstrb,
    output reg         wb_wvalid,
    input  wire        wb_rready
);

// Módulo auxiliar: ventana3x3.v
module ventana3x3(
    input  wire [7:0]  pix_e[2],
    input  wire [7:0]  pix_s[2],
    output reg [15:0] resultado
);
    // Implementación del módulo auxiliar
endmodule

// Comportamiento en función de los eventos y estado
always @(posedge aclk) begin
    if (~aresetn) begin
        CTRL.EN <= 1;
        CTRL.IRQ_EN <= 1;
        ESTADO.FIN <= 0;
        CUENTA.VALOR <= 0;
    end else begin
        // Implementación del comportamiento en función de los eventos y estado
    end
end

// Comportamiento del núcleo Sobel
always @(posedge aclk) begin
    if (~aresetn) begin
        pix_e <= '0;
        pix_s <= '0;
    end else begin
        // Implementación del comportamiento del núcleo en función de los eventos y estado
    end
end

// Comportamiento del FIFO de salida
always @(posedge aclk) begin
    if (~aresetn) begin
        fifo_data <= 16'd0;
    end else begin
        // Implementación del comportamiento del FIFO en función de los eventos y estado
    end
end

// Comportamiento de la interfaz con el núcleo Avalon-MM
always @(posedge aclk) begin
    if (~aresetn) begin
        avalon_addr <= '0;
        avalon_wdata <= '0;
        avalon_wstrb <= 4'd0;
        avalon_wvalid <= 1'b0;
    end else begin
        // Implementación del comportamiento de la interfaz en función de los eventos y estado
    end
end

// Comportamiento de la interfaz con el núcleo Avalon-ST
always @(posedge aclk) begin
    if (~aresetn) begin
        avalon_addr_st <= '0;
        avalon_wdata_st <= '0;
        avalon_wstrb_st <= 4'd0;
        avalon_wvalid_st <= 1'b0;
    end else begin
        // Implementación del comportamiento de la interfaz en función de los eventos y estado
    end
end

// Comportamiento de la interfaz con el núcleo Wishbone
always @(posedge aclk) begin
    if (~aresetn) begin
        wb_addr <= '0;
        wb_wdata <= '0;
        wb_wstrb <= 4'd0;
        wb_wvalid <= 1'b0;
    end else begin
        // Implementación del comportamiento de la interfaz en función de los eventos y estado
    end
end

// Comportamiento de la interfaz con el núcleo Sobel
always @(posedge aclk) begin
    if (~aresetn) begin
        pix_e <= '0;
        pix_s <= '0;
    end else begin
        // Implementación del comportamiento de la interfaz en función de los eventos y estado
    end
end

// Ventana 3x3
ventana3x3 ventana3x3_inst(
    .pix_e(pix_e),
    .pix_s(pix_s),
    .resultado(resultado)
);

endmodule
