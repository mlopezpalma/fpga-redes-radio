```verilog
// axi_mem_solapado: memoria con esclavo AXI4 de 20a (ráfagas INCR, WRAP y FIXED, WSTRB, BID y RID,
// SLVERR fuera de la memoria) que acepta la AR siguiente en el ciclo en que pasa el último dato de R

module axi_mem_solapado (
    // señales de control
    input  clk,
    input  rst,

    // señales de escritura
    input  awvalid,
    output logic awready,
    input  [DW-1:0] awaddr,
    input  [AW-1:0] awlen,
    input  [2:0] awburst,
    input  [AW-1:0] awprot,

    // señales de escritura (continuación)
    input  wvalid,
    output logic wready,
    input  [DW-1:0] wdata,
    input  [AW-1:0] wstrb,
    input  wlast,

    // señales de lectura
    input  arvalid,
    output logic arready,
    input  [DW-1:0] araddr,
    input  [IDW-1:0] arlen,
    input  [2:0] arburst,
    input  [AW-1:0] arprot,

    // señales de lectura (continuación)
    output logic rvalid,
    output logic rready,
    output [DW-1:0] rdata,
    output [IDW-1:0] rresp,
    output logic [PAL-1:0] rid,

    // señales de respuesta
    output logic bvalid,
    input  bready,
    output [IDW-1:0] bresp,
    output logic [PAL-1:0] bid
);

// configuración
parameter DW = 32;         // ancho de palabra en bytes (DW = 32)
parameter AW = 16;         // ancho del bus de adresses (AW = 16)
parameter IDW = 4;         // ancho del bus de datos de respuesta (IDW = 4)
parameter PAL = 256;       // palabras de memoria

// señales internas
logic [PAL-1:0] dir;
logic [3:0] strobe;
logic err;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        awready <= 1'b0;
        wready <= 1'b0;
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        dir <= 'b0;
        strobe <= 'b0;
        err <= 1'b0;
    end else if (awvalid && !err) begin
        awready <= 1'b1;
        dir <= {awaddr[AW-2:0], 1'b0};
        strobe <= wstrb & ~dir[PAL-1];
    end

    if (!err) begin
        if (awvalid && !err) begin
            for (int i = 0; i < AW; i++) begin
                if ((wstrb[i] == 1'b1) && (dir[PAL-1] == 1'b0)) begin
                    dir[PAL-1] <= 1'b1;
                end
            end
        end else if (wvalid && !err) begin
            for (int i = 0; i < AW; i++) begin
                if ((wstrb[i] == 1'b1) && (dir[PAL-1] == 1'b0)) begin
                    dir[PAL-1] <= 1'b1;
                end
            end
        end else if (arvalid && !err) begin
            arready <= 1'b1;
            dir <= {araddr[AW-2:0], 1'b0};
            strobe <= 'b0;
        end
    end

    if (!err) begin
        // calcular la siguiente dirección
        case (awburst)
            3'b010:
                dir[PAL] <= ((dir[PAL-1] + (1 << AW)) & {(1 << AW)-1});
            2'b01:
                dir[PAL] <= ((dir[PAL-1] + 1) & {(1 << AW)-1});
            default:
                dir[PAL] <= dir[PAL-1];
        endcase
    end

    if (!err) begin
        // calcular el strobe de cada dato
        for (int i = 0; i < IDW; i++) begin
            strobe[i] <= ((strobes[i]) & (~dir[PAL-1]));
        end
    end

end

always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular la respuesta
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        rvalid <= 1'b1;
        bvalid <= 1'b1;
        bid <= dir[PAL-2:0];
    end else begin
        rvalid <= 1'b0;
        bvalid <= 1'b0;
        bid <= 'b0;
    end

end

// señales de salida (continuación)
always @(posedge clk or posedge rst) begin
    if (!err) begin
        // calcular el RDATA y RRESP
        for (int i = 0; i < IDW; i++) begin
            rdata[i] <= ((strobes[i]) & (~dir[PAL-1])) ? {dir[PAL-2:0], 1'b0} : 'b0;
            rresp[i] <= OKAY;
        end
    end else begin
        // enviar la respuesta de error
        bresp <= SLVERR;
    end

end

// señales de salida (contin