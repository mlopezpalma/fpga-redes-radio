module axi_lite_mac (
    // Puertos de señalización
    input  wire clk,
    input  wire rst,

    // Puertos AXI4-Lite
    output wire s_axi_awvalid,
    input  wire s_axi_awready,
    output wire s_axi_wvalid,
    input  wire s_axi_wready,
    output wire s_axi_bvalid,
    input  wire s_axi_bready,
    output wire s_axi_arvalid,
    input  wire s_axi_arready,
    output wire s_axi_rvalid,
    input  wire s_axi_rready,

    // Datos de lectura y escritura
    output reg [31:0] s_axi_awaddr,
    output reg [3:0]   s_axi_wstrb,
    output reg [31:0]  s_axi_wdata,
    input  wire [31:0] s_axi_rdata,

    // Respuesta de escritura y lectura
    output wire bresp,
    output wire rresp
);

// Definición de constantes
parameter AW = 5;
parameter OKAY = 2'b00;
parameter SLVERR = 2'b01;

// Registros para el controlador
reg [31:0] a, b, acc, n;
reg [15:0] prod;

// Estado actual del controlador
reg [3:0] ctrl;

// Estado de los bits de strb
reg [3:0] strb;

// Estados de escritura y lectura
reg [1:0] estado_escrita;
reg [1:0] estado_lectura;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        a <= 'd0;
        b <= 'd0;
        acc <= 'd0;
        n <= 'd0;
        prod <= 'd0;
        ctrl <= 'd0;
        strb <= 'd0;
        estado_escrita <= 'd2;
        estado_lectura <= 'd0;
    end
end

// Controlador de escritura
always @(posedge clk) begin
    case (estado_escrita)
        2'b10: begin
            s_axi_awaddr <= a;
            s_axi_wstrb <= strb;
            s_axi_wdata <= b;
            estado_escrita <= 'd11;
        end
        2'b11: begin
            if (s_axi_bvalid == 1'b1) begin
                case (ctrl)
                    4'd0: prod <= a * b;
                    4'd1: acc <= acc + prod;
                    default: acc <= 'd0;
                end
                estado_escrita <= 'd00;
            end
        end
    endcase
end

// Controlador de lectura
always @(posedge clk) begin
    case (estado_lectura)
        2'b10: begin
            s_axi_araddr <= a;
            estado_lectura <= 'd11;
        end
        2'b11: begin
            if (s_axi_rvalid == 1'b1) begin
                case (ctrl)
                    4'd0: prod <= a * b;
                    default: prod <= 'd0;
                end
                s_axi_rdata <= {prod[15:0], acc, n};
                estado_lectura <= 'd00;
            end
        end
    endcase
end

// Controlador de escritura y lectura
always @(posedge clk) begin
    if (s_axi_awvalid == 1'b1 && s_axi_wvalid == 1'b1) begin
        a <= s_axi_awaddr;
        b <= s_axi_wdata;
        strb <= s_axi_wstrb;
        ctrl <= s_axi_awaddr[3:0];
    end

    if (s_axi_arvalid == 1'b1 && s_axi_rready == 1'b1) begin
        a <= s_axi_araddr;
    end
end

// Respuesta de escritura y lectura
always @(posedge clk) begin
    case (ctrl)
        4'd0: bresp <= OKAY;
        default: bresp <= SLVERR;
    end

    if (s_axi_bvalid == 1'b1 && s_axi_bready == 1'b1) begin
        case (ctrl)
            4'd1: bresp <= OKAY;
            default: bresp <= SLVERR;
        end
    end

    case (estado_lectura)
        2'b10: rresp <= OKAY;
        2'b11: rresp <= SLVERR;
    endcase
end

// Estado de los bits de strb
always @(posedge clk) begin
    if (s_axi_awvalid == 1'b1 && s_axi_wvalid == 1'b1) begin
        strb <= s_axi_wstrb;
    end
end

endmodule
