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
    output wire       Clic_Cnt
);

// registro para la dirección actual de escritura
reg [AW-1:0] dir_actual;

// registro para los datos a escribir
reg [DW-1:0] dat_actual;

// registro para el byte seleccionado para escritura
reg [3:0] wstrb_actual;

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
        wstrb_actual <= '0;
    end else begin
        // procesar escritura
        if (s_axi_arready && s_axi_awready) begin
            if (s_axi_wvalid && ~dir_actual[AW-1]) begin
                dir_actual <= s_axi_awaddr;
                dat_actual <= s_axi_wdata;
                wstrb_actual <= s_axi_wstrb;
            end else if (s_axi_wvalid && dir_actual[AW-1] && dir_actual != s_axi_awaddr) begin
                // escritura en 3 ciclos
                s_axi_bvalid <= ~dir_actual[AW-1];
                s_axi_bready <= s_axi_bready; // Dejarlo igual a su valor anterior
            end else if (s_axi_wvalid && dir_actual == s_axi_awaddr) begin
                // escritura en un ciclo
                dat_actual <= s_axi_wdata;
                wstrb_actual <= s_axi_wstrb;
            end
        end

        // procesar lectura
        if (s_axi_arready) begin
            if (~dir_actual[AW-1]) begin
                s_axi_rvalid <= 1;
                s_axi_rdata <= dat_actual;
                s_axi_rready <= s_axi_rready; // Dejarlo igual a su valor anterior
            end else if (dir_actual[AW-1] && dir_actual != s_axi_araddr) begin
                // lectura en 2 ciclos
                s_axi_rvalid <= ~dir_actual[AW-1];
                s_axi_rdata <= {32'h80000000, anterior};
                s_axi_rready <= s_axi_rready; // Dejarlo igual a su valor anterior
            end else if (dir_actual == s_axi_araddr) begin
                // lectura en un ciclo
                s_axi_rvalid <= 1;
                s_axi_rdata <= {32'h80000000, cuenta_ciclos};
                s_axi_rready <= s_axi_rready; // Dejarlo igual a su valor anterior
            end
        end

        // procesar escritura sin esperar
        if (~dir_actual[AW-1]) begin
            dir_actual <= s_axi_awaddr;
            dat_actual <= s_axi_wdata;
            wstrb_actual <= s_axi_wstrb;
        end
    end
end

// señalización del contador de ciclos
assign Ciclos = cuenta_ciclos;

always @(posedge clk) begin
    if (s_axi_arready && s_axi_awready) Clic_Cnt <= 1; // Dejarlo igual a su valor anterior
end

endmodule
