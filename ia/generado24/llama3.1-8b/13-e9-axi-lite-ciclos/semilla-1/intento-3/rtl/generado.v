module axi_lite_ciclos #(
    parameter AW = 5 // Ancho de la dirección de escritura
)(
    input wire clk,
    input wire rst,

    // Puertos AXI4-Lite
    output reg [AW-1:0] s_axi_awaddr,
    output reg [2:0] s_axi_awprot,
    output reg s_axi_awvalid,
    input wire s_axi_awready,

    output reg [31:0] s_axi_wdata,
    output reg [2:0] s_axi_wstrb,
    output reg s_axi_wvalid,
    input wire s_axi_wready,

    output reg [1:0] s_axi_bresp,
    input wire s_axi_bvalid,
    output reg s_axi_bready,

    output reg [AW-1:0] s_axi_araddr,
    output reg [2:0] s_axi_arprot,
    output reg s_axi_arvalid,
    input wire s_axi_arready,

    input wire [31:0] s_axi_rdata,
    input wire [1:0] s_axi_rresp,
    input wire s_axi_rvalid,
    output reg s_axi_rready
);

// Registros de la memoria
reg [31:0] mem [15:0];

// Contador de ciclos
reg [31:0] contador;

initial begin
    // Inicializa el contador a 0 al resetear
    contador <= 32'd0;
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        contador <= 32'd0;
    end else begin
        contador <= contador + 1;
    end
end

// Mapeo de la memoria
reg [AW-1:0] temp;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        contador <= 32'd0;
        temp <= 16'h000;
    end else begin
        contador <= contador + 1;
        temp <= mem[13];
    end
end

assign s_axi_awaddr = temp;
assign s_axi_araddr = temp;

// Escritura en el registro CICLOS
always @(posedge clk) begin
    if (s_axi_awvalid && s_axi_wvalid) begin
        case (mem[s_axi_awaddr])
            16'h1C: begin
                // Si se intenta escribir en CICLOS, responde SLVERR
                s_axi_bresp = 2'b10;
                s_axi_bvalid <= 1'b1;
                s_axi_wready <= 1'b0;
            end
        endcase
    end else begin
        // Si no se está escribiendo en CICLOS, escribe el valor en la memoria
        if (s_axi_awvalid && s_axi_awaddr != 16'h1C) begin
            // Crear una variable temporal para almacenar el resultado de la operación
            reg [31:0] temp_data;
            temp_data = {32{~s_axi_wstrb[0]}^s_axi_wdata};
            mem[s_axi_awaddr] <= temp_data;
            s_axi_bresp = 2'b00;
            s_axi_bvalid <= 1'b1;
            s_axi_wready <= 1'b1;
        end
    end
end

// Lectura del registro CICLOS
always @(posedge clk) begin
    if (s_axi_arvalid) begin
        case (mem[s_axi_araddr])
            16'h1C: begin
                // Si se lee CICLOS, responde el valor actual del contador
                s_axi_rdata <= contador;
                s_axi_rresp = 2'b00;
                s_axi_rvalid <= 1'b1;
                s_axi_arready <= 1'b1;
            end
        endcase
    end else begin
        // Si no se está leyendo CICLOS, responde OKAY y el valor actual del contador
        if (s_axi_araddr != 16'h1C) begin
            s_axi_rdata <= mem[s_axi_araddr];
            s_axi_rresp = 2'b00;
            s_axi_rvalid <= 1'b1;
            s_axi_arready <= 1'b1;
        end
    end
end

// Si se resetea, el contador se reinicia a 0
always @(posedge clk) begin
    if (rst == 1'b1) begin
        contador <= 32'd0;
    end
end

endmodule
