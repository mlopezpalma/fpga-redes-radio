module axi_mem_solapado(
    input  logic clk,
    input  logic rst,

    // señales de escritura
    input  logic awvalid,
    output logic awready,
    input  logic [AW-1:0] awaddr,
    input  logic [2:0]   awlen,
    input  logic         awburst,
    input  logic [7:0]   wdata,
    input  logic [3:0]   wstrb,
    input  logic         wlast,

    // señales de lectura
    output logic rvalid,
    output logic [IDW-1:0] rdata,
    output logic rresp,
    output logic rlast,

    // señales AXI4
    input  logic arvalid,
    output logic arready,
    input  logic [AW-1:0] araddr,
    input  logic [2:0]   arlen,
    input  logic         arburst,
    output logic bvalid,
    input  logic bready,

    // señales de error
    output logic slvrrr
);

// definición de constantes
localparam DW = 32;
localparam AW = 16;
localparam IDW = 4;
localparam PAL = 256;

// variables internas
reg [PAL-1:0] memoria[0:PAL-1];
reg [3:0]     strobe[0:PAL-1];

// bloque de escritura
always @(posedge clk) begin
    if (rst) begin
        // reset a cero la memoria y los strobes
        for (int i = 0; i < PAL; i++) begin
            memoria[i] <= 0;
            strobe[i] <= 0;
        end
    end else if (awvalid && awready) begin
        // calcular las direcciones de los datos a escribir
        reg [3:0]   len = awlen;
        reg [PAL-1:0] addr = awaddr;
        reg [2:0]   burst = awburst;

        for (int i = 0; i < len + 1; i++) begin
            // calcular la dirección del dato
            reg [PAL-1:0] dir = addr + (i * (1 << burst));

            // verificar si el dato está fuera de la memoria
            if (dir >= PAL) begin
                slvrrr <= 1;
                bvalid <= 0;
                break;
            end

            // calcular los strobes del dato
            strobe[dir] = wstrb;

            // escribir el dato en la memoria
            memoria[dir] <= wdata;
        end

        // enviar respuesta de escritura
        if (len + 1 == PAL) begin
            bvalid <= 1;
            rresp <= OKAY;
        end else begin
            slvrrr <= 1;
            bvalid <= 0;
        end
    end
end

// bloque de lectura
always @(posedge clk) begin
    if (rst) begin
        // reset a cero la memoria y los strobes
        for (int i = 0; i < PAL; i++) begin
            memoria[i] <= 0;
            strobe[i] <= 0;
        end
    end else if (arvalid && arready) begin
        // calcular las direcciones de los datos a leer
        reg [3:0]   len = arlen;
        reg [PAL-1:0] addr = araddr;
        reg [2:0]   burst = arburst;

        for (int i = 0; i < len + 1; i++) begin
            // calcular la dirección del dato
            reg [PAL-1:0] dir = addr + (i * (1 << burst));

            // verificar si el dato está fuera de la memoria
            if (dir >= PAL) begin
                slvrrr <= 1;
                rvalid <= 0;
                break;
            end

            // calcular los strobes del dato
            reg [3:0]   s = strobe[dir];

            // leer el dato de la memoria
            rdata[3*i+2:3*i] <= memoria[dir][31:24];
            rdata[3*i+1:3*i] <= memoria[dir][23:16];
            rdata[3*i  :3*i] <= memoria[dir][15:8];

            // enviar respuesta de lectura
            if (i == len) begin
                rvalid <= 1;
                rresp <= OKAY;
            end else begin
                slvrrr <= 1;
                rvalid <= 0;
            end
        end
    end
end

// bloque de solapamiento
always @(posedge clk) begin
    if (rst) begin
        // reset a cero la memoria y los strobes
        for (int i = 0; i < PAL; i++) begin
            memoria[i] <= 0;
            strobe[i] <= 0;
        end
    end else if (arvalid && arready) begin
        // calcular las direcciones de los datos a leer
        reg [3:0]   len = arlen;
        reg [PAL-1:0] addr = araddr;
        reg [2:0]   burst = arburst;

        for (int i = 0; i < len + 1; i++) begin
            // calcular la dirección del dato
            reg [PAL-1:0] dir = addr + (i * (1 << burst));

            // verificar si el dato está fuera de la memoria
            if (dir >= PAL) begin
                slvrrr <= 1;
                rvalid <= 0;
                break;
            end

            // calcular los strobes del dato
            reg [3:0]   s = strobe[dir];

            // leer el dato de la memoria
            rdata[3*i+2:3*i] <= memoria[dir][31:24];
            rdata[3*i+1:3*i] <= memoria[dir][23:16];
            rdata[3*i  :3*i] <= memoria[dir][15:8];

            // enviar respuesta de lectura
            if (i == len) begin
                rvalid <= 1;
                rresp <= OKAY;
            end else begin
                slvrrr <= 1;
                rvalid <= 0;
            end
        end
    end
end

// bloque de solapamiento con escritura
always @(posedge clk) begin
    if (rst) begin
        // reset a cero la memoria y los strobes
        for (int i = 0; i < PAL; i++) begin
            memoria[i] <= 0;
            strobe[i] <= 0;
        end
    end else if (awvalid && awready) begin
        // calcular las direcciones de los datos a escribir
        reg [3:0]   len = awlen;
        reg [PAL-1:0] addr = awaddr;
        reg [2:0]   burst = awburst;

        for (int i = 0; i < len + 1; i++) begin
            // calcular la dirección del dato
            reg [PAL-1:0] dir = addr + (i * (1 << burst));

            // verificar si el dato está fuera de la memoria
            if (dir >= PAL) begin
                slvrrr <= 1;
                bvalid <= 0;
                break;
            end

            // calcular los strobes del dato
            reg [3:0]   s = wstrb;

            // escribir el dato en la memoria
            memoria[dir] <= wdata;

            // enviar respuesta de escritura
            if (i == len) begin
                bvalid <= 1;
                rresp <= OKAY;
            end else begin
                slvrrr <= 1;
                bvalid <= 0;
            end
        end
    end
end

// bloque de solapamiento con lectura y escritura
always @(posedge clk) begin
    if (rst) begin
        // reset a cero la memoria y los strobes
        for (int i = 0; i < PAL; i++) begin
            memoria[i] <= 0;
            strobe[i] <= 0;
        end
    end else if (awvalid && awready || arvalid && arready) begin
        // calcular las direcciones de los datos a escribir y leer
        reg [3:0]   len_w = awlen;
        reg [PAL-1:0] addr_w = awaddr;
        reg [2:0]   burst_w = awburst;

        reg [3:0]   len_r = arlen;
        reg [PAL-1:0] addr_r = araddr;
        reg [2:0]   burst_r = arburst;

        for (int i = 0; i < len_w + 1; i++) begin
            // calcular la dirección del dato a escribir
            reg [PAL-1:0] dir_w = addr_w + (i * (1 << burst_w));

            // verificar si el dato está fuera de la memoria
            if (dir_w >= PAL) begin
                slvrrr <= 1;
                bvalid <= 0;
                break;
            end

            // calcular los strobes del dato a escribir
            reg [3:0]   s_w = wstrb;

            // escribir el dato en la memoria
            memoria[dir_w] <= wdata;

            // enviar respuesta de escritura
            if (i == len_w) begin
                bvalid <= 1;
                rresp <= OKAY;
            end else begin
                slvrrr <= 1;
                bvalid <= 0;
            end

            for (int j = 0; j < len_r + 1; j++) begin
                // calcular la dirección del dato a leer
                reg [PAL-1:0] dir_r = addr_r + (j * (1 << burst_r));

                // verificar si el dato está fuera de la memoria
                if (dir_r >= PAL) begin
                    slvrrr <= 1;
                    rvalid <= 0;
                    break;
                end

                // calcular los strobes del dato a leer
                reg [3:0]   s_r = strobe[dir_r];

                // leer el dato de la memoria
                rdata[3*j+2:3*j] <= memoria[dir_r][31:24];
                rdata[3*j+1:3*j] <= memoria[dir_r][23:16];
                rdata[3*j  :3*j] <= memoria[dir_r][15:8];

                // enviar respuesta de lectura
                if (j == len_r) begin
                    rvalid <= 1;
                    rresp <= OKAY;
                end else begin
                    slvrrr <= 1;
                    rvalid <= 0;
                end

                if (i == len_w && j == len_r) begin
                    // enviar respuesta de escritura y lectura
                    bvalid <= 1;
                    rvalid <= 1;
                    rresp <= OKAY;
                end else begin
                    slvrrr <= 1;
                    bvalid <= 0;
                    rvalid <= 0;
                end

            end
        end
    end
end

endmodule
