module axi_lite_ciclos #(
    parameter AW = 5,
    parameter DW = 32
) (
    input  wire         clk,        // clock
    input  wire         rst,        // reset (alta)
    // maestro AXI4-Lite
    output reg [AW-1:0] s_axi_awaddr, // dirección de escritura (AW-1 bits)
    output reg [DW-1:0] s_axi_wdata,  // datos a escribir (DW-1 bits)
    output wire        s_axi_wstrb,  // byte seleccionado para escritura
    output wire        s_axi_bvalid, // válida la respuesta de escritura
    input  wire        s_axi_bready, // lista el maestro la respuesta de escritura
    input  wire [AW-1:0] s_axi_araddr, // dirección de lectura (AW-1 bits)
    output reg [DW-1:0] s_axi_rdata,  // datos leídos (DW-1 bits)
    output wire        s_axi_rvalid, // válida la respuesta de lectura
    input  wire        s_axi_rready, // lista el maestro la respuesta de lectura
    // señalización del contador de ciclos
    output reg [31:0] Ciclos,
    output reg       Clic_Cnt
);

// registro para la dirección actual de escritura
reg [AW-1:0] dir_actual;

// registro para los datos a escribir
reg [DW-1:0] dat_actual;

// señalización del contador de ciclos
reg [31:0] cuenta_ciclos;
reg [31:0] anterior;

always @(posedge clk) begin
    if (rst) begin
        // resetear el contador de ciclos
        cuenta_ciclos <= 32'h00000000;
        anterior <= 32'hffffffff;
    end else begin
        // actualizar el contador de ciclos
        cuenta_ciclos <= cuenta_ciclos + 1;
    end
end

// señalización del maestro AXI4-Lite
always @(posedge clk) begin
    if (rst) begin
        s_axi_awaddr <= '0;
        s_axi_wdata <= '0;
        dir_actual <= '0;
        dat_actual <= '0;
    end else begin
        // procesar escritura
        if (~dir_actual[AW-1]) begin
            dir_actual <= s_axi_awaddr;
            dat_actual <= s_axi_wdata;
        end

        // procesar lectura
        if (s_axi_arready) begin
            if (~dir_actual[AW-1]) begin
                s_axi_rvalid <= 1;
                s_axi_rdata <= dat_actual;
            end else if (dir_actual == s_axi_araddr) begin
                // lectura en un ciclo
                s_axi_rvalid <= 1;
                s_axi_rdata <= {32'h80000000, cuenta_ciclos};
            end
        end

        // procesar escritura sin esperar
        if (~dir_actual[AW-1]) begin
            dir_actual <= s_axi_awaddr;
            dat_actual <= s_axi_wdata;
        end
    end
end

// señalización del contador de ciclos
assign Ciclos = cuenta_ciclos;

always @(posedge clk) begin
    if (s_axi_bvalid && ~dir_actual[AW-1]) Clic_Cnt <= 1;
end

endmodule
