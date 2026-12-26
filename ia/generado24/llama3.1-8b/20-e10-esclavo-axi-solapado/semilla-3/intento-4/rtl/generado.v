module axi_mem_solapado(
    input clk,
    input rst,

    // señales del maestro (AXIM)
    input awvalid,       // petición de escritura válida
    output logic [1:0]   awready,      // petición de escritura lista
    input [31:0]         awaddr,       // dirección de la petición de escritura
    input [7:0]          awlen,        // longitud de la petición de escritura (datos - 1)
    input [2:0]          awburst,      // modo de transferencia de la petición de escritura (INCR, FIXED, WRAP)

    output logic         wvalid,       // dato de escritura válido
    input logic          wready,       // dato de escritura listo
    input [31:0]         wdata,        // datos de escritura
    input [3:0]          wstrb,        // máscara de byte de los datos de escritura (WSTRB)
    input logic          wlast,        // último dato de una petición de escritura

    output logic         arvalid,      // petición de lectura válida
    input logic          arready,      // petición de lectura lista
    input [31:0]         araddr,       // dirección de la petición de lectura
    input [7:0]          arlen,        // longitud de la petición de lectura (datos - 1)
    input [2:0]          arburst,      // modo de transferencia de la petición de lectura (INCR, FIXED, WRAP)

    output logic         rvalid,       // dato de lectura válido
    input logic          rready,       // dato de lectura listo
    output [31:0]        rdata,        // datos de lectura

    output logic         bvalid,       // respuesta válida
    input logic          bready,       // respuesta lista
    output [1:0]         bresp,        // respuesta (OKAY/SLVERR)
);

// comportamiento del módulo
always_comb begin
    // señales de salida
    awready = 1'b1;    // la petición de escritura siempre está lista
    wvalid = 1'b0;     // el dato de escritura no es válido hasta que se envíe
    arvalid = 1'b0;    // la petición de lectura no es válida hasta que se envíe
    bvalid = 1'b0;     // la respuesta no es válida hasta que se envíe
    rvalid = 1'b0;     // el dato de lectura no es válido hasta que se reciba

    logic [31:0] a, d;
    logic [7:0] n;
    logic [2:0] rafaga;

    if (awvalid) begin
        wvalid = 1'b1;
        awready = 1'b1;
    end

    if (arvalid) begin
        arready = 1'b1;
    end

    if (bvalid) begin
        bready = 1'b1;
    end

    logic [31:0] strobe;

    case (awburst)
        FIXED: begin
            a = awaddr;
            n = awlen;
            d = a;
        end
        INCR: begin
            a = awaddr + (awlen * 4);
            d = a;
            n = awlen;
        end
        WRAP: begin
            a = awaddr;
            d = siguiente(a, awlen, 4, INCR);
            n = awlen;
        end
    endcase

    strobe = strobe_valido(d, 4);

    if (ilegal(d, n, 4)) begin
        bresp = SLVERR;  // respuesta de error si la petición no es legal
    end else begin
        rdata = palabra(d);
        rvalid = 1'b1;
    end

endfunction

// función para calcular la dirección siguiente en el modo INCR
function logic [31:0] siguiente(logic [31:0] a, logic [7:0] longitud, logic [2:0] nb, logic [2:0] rafaga);
    case (rafasta)
        FIXED: begin
            return a;
        end
        WRAP: begin
            return (a & ~((1 << 4) - 1)) | (((a + (1 << 4)) & ((1 << 4) - 1)));
        end
        INCR: begin
            return a + (longitud * (1 << 2));
        end
    endcase
endfunction

// función para calcular los carriles de byte válidos
function logic [2:0] strobe_valido(logic [31:0] a, logic [7:0] nb);
    logic [2:0] bajo, alto;
    bajo = (a % 4) << 1;
    alto = ((a & ~((1 << 2) - 1)) % 4 + (1 << 2) - 1) << 1;
    return {bajo, alto};
endfunction

// función para verificar si una petición es legal
function logic [31:0] ilegal(logic [31:0] a, logic [7:0] longitud, logic [7:0] nb, logic [2:0] rafaga);
    logic [31:0] m;
    if (longitud > 15) begin
        m = m + 32'd1;    // AxSIZE mayor que el bus
    end

    case (rafasta)
        WRAP: begin
            if ((longitud + 1) != {2, 4, 8}) begin
                m = m + 32'd1;    // WRAP de longitud distinta de 2, 4 o 8
            end

            if (a % 4) begin
                m = m + 32'd1;    // WRAP con dirección no alineada
            end
        end
        FIXED: begin
            if (longitud > 15) begin
                m = m + 32'd1;    // FIXED de más de 16 datos
            end
        end
        INCR: begin
            logic [31:0] ultimo;
            ultimo = (a & ~((1 << 2) - 1)) + longitud * (1 << 2) + (1 << 2) - 1;
            if (a / 4096 != ultimo / 4096) begin
                m = m + 32'd1;    // cruza un límite de 4 KB
            end
        end
    endcase

    return m;
endfunction

// función para calcular el RDATA y RLAST
function logic [31:0] palabra(logic [31:0] a);
    logic [7:0] base;
    base = (a / 4) * 4;
    return {base[7:0], base[15:8], base[23:16], base[31:24]};
endfunction

endmodule
