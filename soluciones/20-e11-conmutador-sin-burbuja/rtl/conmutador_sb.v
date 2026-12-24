// 20-e11-conmutador-sin-burbuja (ejercicio 11): 20b con el arbitraje hecho en el
// ciclo del último dato, sin ciclo vacío entre paquetes.
// Interconexión AXI-Stream de M maestros a S esclavos.
// Cada maestro manda paquetes (TLAST en el último dato) con su destino en
// TDEST, fijo dentro del paquete. Un árbitro por salida concede la salida a
// un maestro y se la deja hasta TLAST: los paquetes no se mezclan.
//   compartido = 0: crossbar, cada salida tiene su árbitro y su turno.
//   compartido = 1: bus compartido, un solo árbitro y un paquete a la vez.
//   fija = 1: prioridad fija (gana el índice menor); 0: turno rotatorio.
// La concesión se registra, pero se decide ya en el ciclo del último dato.
module conmutador_sb #(
    parameter M  = 4,                // maestros (entradas)
    parameter S  = 2,                // esclavos (salidas)
    parameter DW = 16,               // ancho de TDATA
    parameter MB = (M > 1) ? $clog2(M) : 1,   // bits de índice de maestro
    parameter DB = (S > 1) ? $clog2(S) : 1    // bits de TDEST
) (
    input  wire            clk,
    input  wire            rst,      // síncrono, activo a nivel alto
    input  wire            compartido,
    input  wire            fija,
    // entradas: los maestros
    input  wire [M*DW-1:0] s_tdata,
    input  wire [M*DB-1:0] s_tdest,
    input  wire [M-1:0]    s_tlast,
    input  wire [M-1:0]    s_tvalid,
    output reg  [M-1:0]    s_tready,
    // salidas: los esclavos
    output reg  [S*DW-1:0] m_tdata,
    output reg  [S*MB-1:0] m_tid,    // de qué maestro viene el dato
    output reg  [S-1:0]    m_tlast,
    output reg  [S-1:0]    m_tvalid,
    input  wire [S-1:0]    m_tready
);
    reg [S-1:0]  ocupada;            // la salida tiene dueño
    reg [MB-1:0] dueno [0:S-1];      // maestro dueño de cada salida
    reg [MB-1:0] turno [0:S];        // turno rotatorio de cada árbitro;
                                     // el S es el del bus compartido

    // árbitro: {hallado, ganador} entre las peticiones p, empezando en t
    function [MB:0] elige;
        input [M-1:0]  p;
        input [MB-1:0] t;
        input          fij;
        integer k, c;
        reg hallado;
        reg [MB-1:0] g;
        begin
            hallado = 1'b0;
            g = {MB{1'b0}};
            for (k = 0; k < M; k = k + 1) begin
                c = fij ? k : ((t + k >= M) ? t + k - M : t + k);
                if (!hallado && p[c]) begin
                    hallado = 1'b1;
                    g = c;
                end
            end
            elige = {hallado, g};
        end
    endfunction

    function [MB-1:0] mas1;          // i + 1 módulo M
        input [MB-1:0] i;
        begin
            mas1 = (i == M - 1) ? {MB{1'b0}} : i + 1'b1;
        end
    endfunction

    // peticiones: el maestro m pide la salida de su TDEST
    reg [S*M-1:0] pide;              // M bits por salida
    integer m, s;
    always @* begin
        for (s = 0; s < S; s = s + 1)
            for (m = 0; m < M; m = m + 1)
                pide[s*M + m] = s_tvalid[m] && (s_tdest[m*DB +: DB] == s);
    end

    // camino de datos: multiplexores M a 1 por salida y S a 1 de vuelta
    always @* begin
        s_tready = {M{1'b0}};
        for (s = 0; s < S; s = s + 1) begin
            m_tdata[s*DW +: DW] = s_tdata[dueno[s]*DW +: DW];
            m_tlast[s]  = s_tlast[dueno[s]];
            m_tvalid[s] = ocupada[s] && s_tvalid[dueno[s]];
            m_tid[s*MB +: MB] = dueno[s];
            if (ocupada[s] && m_tready[s])
                s_tready[dueno[s]] = 1'b1;
        end
    end

    // fin: el último dato de la salida pasa en este ciclo; su dueño no puede
    // volver a pedir (lo que tiene en TVALID es ese último dato)
    reg [S-1:0] fin;
    reg [M-1:0] excl;
    always @* begin
        excl = {M{1'b0}};
        for (s = 0; s < S; s = s + 1) begin
            fin[s] = m_tvalid[s] && m_tready[s] && m_tlast[s];
            if (fin[s]) excl[dueno[s]] = 1'b1;
        end
    end

    // arbitraje y liberación
    reg [MB:0] e;
    always @(posedge clk) begin
        if (rst) begin
            ocupada <= {S{1'b0}};
            for (s = 0; s <= S; s = s + 1) turno[s] <= {MB{1'b0}};
            for (s = 0; s < S; s = s + 1) dueno[s] <= {MB{1'b0}};
        end else begin
            for (s = 0; s < S; s = s + 1)   // el último dato libera la salida
                if (m_tvalid[s] && m_tready[s] && m_tlast[s])
                    ocupada[s] <= 1'b0;
            if (compartido) begin
                if ((ocupada & ~fin) == {S{1'b0}}) begin
                    e = elige(s_tvalid & ~excl, turno[S], fija);
                    if (e[MB]) begin
                        ocupada[s_tdest[e[MB-1:0]*DB +: DB]] <= 1'b1;
                        dueno[s_tdest[e[MB-1:0]*DB +: DB]]   <= e[MB-1:0];
                        turno[S] <= mas1(e[MB-1:0]);
                    end
                end
            end else begin
                for (s = 0; s < S; s = s + 1)
                    if (!ocupada[s] || fin[s]) begin
                        e = elige(pide[s*M +: M] & ~excl, turno[s], fija);
                        if (e[MB]) begin
                            ocupada[s] <= 1'b1;
                            dueno[s]   <= e[MB-1:0];
                            turno[s]   <= mas1(e[MB-1:0]);
                        end
                    end
            end
        end
    end
endmodule
