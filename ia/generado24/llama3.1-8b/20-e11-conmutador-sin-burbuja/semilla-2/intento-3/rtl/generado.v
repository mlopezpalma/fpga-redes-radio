module conmutador_sb (
    input  wire   clk,
    input  wire   rst,

    // señales de entrada maestro
    input  wire [M*DW-1:0]  s_tdata,
    input  wire [M-1:0]     s_tdest,      // DB = 1
    input  wire [M-1:0]     s_tlast,
    input  wire [M-1:0]     s_tvalid,

    output reg [S*DW-1:0]   m_tdata,
    output reg [S-1:0]      m_tid,        // TID = 12bits de maestro
    output reg [S-1:0]      m_tlast,
    output reg [S-1:0]      m_tvalid,

    output wire [S-1:0]     m_tready
);

reg [M*DW-1:0] s_data;
reg [M-1:0]    s_valid;
reg [M-1:0]    s_last;

reg [S-1:0]     ocupada;
reg [S-1:0]     dueno;
reg [S+1-1:0]   turno;

parameter M = 4;
parameter S = 2;
parameter DW = 16;

initial
begin
    for (int i = 0; i < S; i++)
        ocupada[i] = 0;
end

always @(posedge clk)
if (rst == 1'b1)
begin
    s_data <= '0;
    s_valid <= '0;
    s_last <= '0;
    m_tvalid <= '0;
    m_tid <= '0;
    m_tlast <= '0;
    for (int i = 0; i < S; i++)
        ocupada[i] = 0;
end
else
begin
    // combinacional del ciclo
    s_valid <= {s_tvalid[M-1], s_valid[M-2:0]};
    s_last <= {s_tlast[M-1], s_last[M-2:0]};
    m_tvalid <= {m_tvalid[S-1], 1'b0};
    for (int i = 0; i < S; i++)
        if (ocupada[i] == 1'b1 && s_valid[dueno[i]] == 1'b1 && s_last[dueno[i]])
            m_tvalid[i] <= 1'b1;
        else
            m_tvalid[i] <= 1'b0;

    // flanco de reloj
    if (m_tvalid[S-1])
    begin
        for (int i = 0; i < S; i++)
            if (ocupada[i] == 1'b1 && s_valid[dueno[i]] == 1'b1)
                m_tid[i] <= dueno[i];
        ocupada <= {s_tdest[S-1], ocupada[S-2:0]};
        for (int i = 0; i < S; i++)
            if (ocupada[i] == 1'b0)
                begin
                    int ganador;
                    ganador = elige(s_valid, turno[S], 1'b0);
                    if (ganador != -1)
                        begin
                            ocupada[i] <= 1'b1;
                            dueno[i] <= ganador;
                            turno[S+1] <= (ganador + 1) % M;
                        end
                end
            else
                begin
                    int ganador;
                    ganador = elige({s_valid[dueno[i]], s_tvalid[M-1]}, turno[i], 1'b0);
                    if (ganador != -1)
                        begin
                            ocupada[i] <= 1'b1;
                            dueno[i] <= ganador;
                            turno[i+1] <= (ganador + 1) % M;
                        end
                end
    end

    // señales de salida
    m_tdata <= s_data[DW*S-1:DW*0];
    m_tid <= s_tdest[S-1:S-1];
    m_tlast <= s_last[S-1:S-1];

end

// función para elegir ganador en caso de prioridad fija o rotatorio
function int elige(input [M-1:0] valid, input [S+1-1:0] turno, input [1:0] fija);
    if (fija == 2'b01)
        begin
            for (int i = 0; i < S; i++)
                if (valid[turno[S+i]] == 1'b1)
                    return turno[S+i];
        end
    else // prioridad rotatoria
        begin
            int ganador;
            ganador = $urandom_range(M);
            while (ganador != -1 && !valid[ganador])
                ganador = $urandom_range(M);
            return ganador;
        end
endfunction

// función para calcular el ganador en caso de prioridad fija o rotatorio
function int elige(input [M-1:0] valid, input [S-1:0] dest, input [S-1:0] data,
                   input [M-1:0] last, input [S-1:0] ready_sal, input [1:0] compartido,
                   input [1:0] fija);
    if (compartido == 2'b01)
        begin
            int ganador;
            ganador = $urandom_range(M);
            while (ganador != -1 && !valid[ganador])
                ganador = $urandom_range(M);
            return ganador;
        end
    else // prioridad rotatoria o fija
        begin
            for (int i = 0; i < S; i++)
                if (!ocupada[i] && valid[dueno[i]])
                    return dueno[i];
        end
endfunction

// función para calcular las señales de salida en caso de prioridad fija o rotatorio
function [S-1:0] salidas(input [M-1:0] valid, input [S-1:0] dest,
                          input [M*DW-1:0] data, input [M-1:0] last,
                          input [S-1:0] ready_sal);
    int ganador;
    ganador = elige(valid, dest, data, last, ready_sal, 2'b00, 1'b0);
    if (ganador != -1)
        begin
            ocupada[dest[ganador]] <= 1'b1;
            dueno[dest[ganador]] <= ganador;
            turno[S+1] <= (ganador + 1) % M;
        end
    else
        begin
            for (int i = 0; i < S; i++)
                if (!ocupada[i])
                    begin
                        ocupada[i] <= 1'b1;
                        dueno[i] <= ganador;
                        turno[i+1] <= (ganador + 1) % M;
                    end
        end

    m_tdata <= data[DW*dueno[S-1]+DW-1:DW*0];
    m_tid <= dest[dueno[S-1]];
    m_tlast <= last[dueno[S-1]];

endfunction

always @(posedge clk)
if (rst == 1'b1)
begin
    s_data <= '0;
    for (int i = 0; i < S; i++)
        ocupada[i] = 0;
end
else
begin
    // señales de entrada maestro
    s_valid <= {s_tvalid[M-1], s_valid[M-2:0]};
    s_last <= {s_tlast[M-1], s_last[M-2:0]};
    for (int i = 0; i < S; i++)
        if (ocupada[i] == 1'b1 && s_valid[dueno[i]] == 1'b1)
            m_tvalid[i] <= 1'b1;
        else
            m_tvalid[i] <= 1'b0;

    // flanco de reloj
    if (m_tvalid[S-1])
    begin
        for (int i = 0; i < S; i++)
            if (ocupada[i] == 1'b1 && s_valid[dueno[i]] == 1'b1)
                m_tid[i] <= dueno[i];
        ocupada <= {s_tdest[S-1], ocupada[S-2:0]};
        for (int i = 0; i < S; i++)
            if (ocupada[i] == 1'b0)
                begin
                    int ganador;
                    ganador = elige(s_valid, turno[S], 1'b0);
                    if (ganador != -1)
                        begin
                            ocupada[i] <= 1'b1;
                            dueno[i] <= ganador;
                            turno[S+1] <= (ganador + 1) % M;
                        end
                end
            else
                begin
                    int ganador;
                    ganador = elige({s_valid[dueno[i]], s_tvalid[M-1]}, turno[i], 1'b0);
                    if (ganador != -1)
                        begin
                            ocupada[i] <= 1'b1;
                            dueno[i] <= ganador;
                            turno[i+1] <= (ganador + 1) % M;
                        end
                end
    end

endmodule
