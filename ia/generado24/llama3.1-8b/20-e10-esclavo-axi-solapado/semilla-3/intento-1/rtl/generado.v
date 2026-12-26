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

// señales internas
logic [31:0] _awaddr;
logic [_AWLEN-1:0] _awlen;
logic [_AWBURST-1:0] _awburst;
logic [3:0] _wstrb;
logic [31:0] _wdata;

logic [31:0] _araddr;
logic [_ARLEN-1:0] _arlen;
logic [_ARBURST-1:0] _arburst;

logic [_PAL-1:0] _pal;
logic [_NB-1:0] _nb;

// comportamiento del módulo
always_comb begin
    // señales de salida
    awready = 1'b1;    // la petición de escritura siempre está lista
    wvalid = 1'b0;     // el dato de escritura no es válido hasta que se envíe
    arvalid = 1'b0;    // la petición de lectura no es válida hasta que se envíe
    bvalid = 1'b0;     // la respuesta no es válida hasta que se envíe
    rvalid = 1'b0;     // el dato de lectura no es válido hasta que se reciba

    // señales internas
    _awaddr = awaddr;
    _awlen = awlen;
    _awburst = awburst;
    _wstrb = wstrb;
    _wdata = wdata;
    _araddr = araddr;
    _arlen = arlen;
    _arburst = arburst;

    // calcular la dirección y longitud de cada dato
    logic [31:0] a, d;
    logic [_NB-1:0] n;
    logic [_AWBURST-1:0] rafaga;
    for (int i = 0; i < _ARLEN + 1; i++) begin
        // calcular la dirección y longitud de cada dato
        if (_ARBURST == FIXED) begin
            d = _araddr;
            n = _arlen;
        end else if (_ARBURST == INCR) begin
            a = _araddr + (i * _nb);
            d = a;
            n = i;
        end else if (_ARBURST == WRAP) begin
            // calcular la dirección de cada dato
            a = _araddr;
            d = siguiente(a, _ARLEN, _NB, INCR, _AW);
            n = _arlen;
        end

        // verificar si la petición es legal
        logic [31:0] strobe;
        strobe = strobe_valido(d, _NB, _nb);
        if (ilegal(d, n, _NB, rafaga)) begin
            bresp = SLVERR;  // respuesta de error si la petición no es legal
            break;
        end

        // calcular el WSTRB y WLAST
        strobe_valido(d, _NB, _nb);
        if (i == _ARLEN) begin
            wlast = 1'b1;    // último dato de una petición de escritura
        end else begin
            wlast = 1'b0;
        end

        // calcular el RDATA y RLAST
        rdata = palabra(d);
        if (i == _ARLEN) begin
            rlast = 1'b1;    // último dato de una petición de lectura
        end else begin
            rlast = 1'b0;
        end

        // actualizar la señal de salida
        if (_ARBURST == FIXED) begin
            arvalid = 1'b1;    // la petición de lectura es válida si es FIXED
        end else begin
            arvalid = (i < _ARLEN);    // la petición de lectura es válida si no se ha terminado
        end

        // actualizar la señal de salida
        if (_ARBURST == WRAP) begin
            bresp = OKAY;  // respuesta de éxito si es WRAP
        end else begin
            bresp = SLVERR;  // respuesta de error si no se ha terminado
        end
    end

    // actualizar la señal de salida
    if (bvalid) begin
        bready = 1'b1;
    end else begin
        bready = 1'b0;
    end

    // calcular el RDATA y RLAST
    if (rvalid) begin
        rdata = palabra(d);
        rlast = 1'b1;    // último dato de una petición de lectura
    end else begin
        rdata = 32'd0;
        rlast = 1'b0;
    end

end

// función para calcular la dirección siguiente en el modo INCR
function logic [31:0] siguiente(logic [31:0] a, logic [_NB-1:0] longitud, logic [_NB-1:0] nb, logic [_AWBURST-1:0] rafaga);
    case (rafasta)
        FIXED: begin
            return a;
        end
        WRAP: begin
            return (a & ~(_nb - 1)) | ((_araddr + _nb) & (_nb - 1));
        end
        INCR: begin
            return _araddr + _nb;
        end
    endcase
endfunction

// función para calcular los carriles de byte válidos
function logic [2:0] strobe_valido(logic [31:0] a, logic [_NB-1:0] nb);
    logic [2:0] bajo, alto;
    bajo = (a % _nb_bus) << 1;
    alto = ((a & ~(_nb - 1)) % _nb_bus + _nb - 1) << 1;
    return {bajo, alto};
endfunction

// función para verificar si una petición es legal
function logic [31:0] ilegal(logic [31:0] a, logic [_NB-1:0] longitud, logic [_NB-1:0] nb, logic [_AWBURST-1:0] rafaga);
    logic [31:0] m;
    if (longitud > (_nb_bus.bit_length() - 1)) begin
        m = m + 32'd1;    // AxSIZE mayor que el bus
    end

    case (rafasta)
        WRAP: begin
            if ((longitud + 1) != {2, 4, 8, 16}) begin
                m = m + 32'd1;    // WRAP de longitud distinta de 2, 4, 8 o 16
            end

            if (a % _nb_bus) begin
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
            ultimo = (a & ~(_nb - 1)) + longitud * _nb + _nb - 1;
            if (a / 4096 != ultimo / 4096) begin
                m = m + 32'd1;    // cruza un límite de 4 KB
            end
        end
    endcase

    return m;
endfunction

// función para calcular el RDATA y RLAST
function logic [31:0] palabra(logic [31:0] a);
    logic [_NB-1:0] base;
    base = (a / _nb_bus) * _nb;
    return {base[7:0], base[15:8], base[23:16], base[31:24]};
endfunction

endmodule
