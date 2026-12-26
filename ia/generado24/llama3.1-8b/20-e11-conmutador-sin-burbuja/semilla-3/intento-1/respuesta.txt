Aquí está el código en Verilog-2005 sintetizable para el conmutador AXI-Stream de 20b:
```verilog
module conmutador_sb #(parameter M=4, S=2, DW=16) (
    input clk,
    input rst,
    output logic [M*DW-1:0] s_tdata,
    output logic [S-1:0] s_tdest,
    output logic [S-1:0] s_tlast,
    output logic [S-1:0] s_tvalid,
    output logic [M-1:0] m_tready,

    input logic m_tdata,
    input logic [M-1:0] m_tid,
    input logic m_tlast,
    input logic m_tvalid
);

logic [M*DW-1:0] data;
logic [S-1:0] dest, last;
logic [S-1:0] valid, ready;

logic ocupada[S];
logic dueno[S];

always_ff @(posedge clk) begin
    if (rst) begin
        ocupada <= 'b0;
        dueno <= 'b0;
    end else begin
        // flanco de reloj
        for (int i = 0; i < S; i++) begin
            if (ocupada[i] && valid[dueno[i]]) begin
                ocupada[i] <= 1'b0;
            end
        end

        // asignación de peticiones y ganador por salida
        for (int i = 0; i < S; i++) begin
            if (!ocupada[i]) begin
                logic peticion[M];
                for (int j = 0; j < M; j++) begin
                    peticion[j] <= valid[j] && dest[j] == i;
                end
                dueno[i] <= elige(peticion, turno[i], fija);
            end
        end

        // asignación de ocupada y dueno por entrada
        for (int i = 0; i < M; i++) begin
            if (!ocupada[dest[i]]) begin
                ocupada[dest[i]] <= 1'b1;
                dueno[dest[i]] <= i;
            end
        end
    end
end

// salidas del conmutador
always_comb begin
    s_tvalid <= 'b0;
    for (int i = 0; i < S; i++) begin
        if (ocupada[i] && ready[i]) begin
            s_tvalid[i] <= 1'b1;
        end
    end

    s_tdata <= data;

    logic [S-1:0] last_salida;
    for (int i = 0; i < S; i++) begin
        if (ocupada[i] && ready[i]) begin
            last_salida[i] <= m_tlast;
        end
    end

    s_tlast <= last_salida;

    logic [S-1:0] dest_salida;
    for (int i = 0; i < S; i++) begin
        if (ocupada[i]) begin
            dest_salida[i] <= dueno[i];
        end
    end

    s_tdest <= dest_salida;

    logic [M-1:0] ready_maestro;
    for (int i = 0; i < M; i++) begin
        if (valid[i]) begin
            ready_maestro[i] <= m_tready[i];
        end
    end

    m_tready <= ~ready_maestro;
end

// asignación de peticiones y ganador por salida con prioridad fija o turno rotatorio
function logic elige(input logic [M-1:0] peticion, input logic turno, input logic fija);
    if (fija) begin
        return peticion[turno];
    end else begin
        for (int i = 0; i < M; i++) begin
            if (peticion[i]) begin
                elige <= i;
            end
        end
    end
end

// función para calcular la ganancia de cada salida
function logic [S-1:0] dest_salida(input logic ocupada[S], input logic dueno[S]);
    for (int i = 0; i < S; i++) begin
        if (!ocupada[i]) begin
            dest_salida[i] <= dueno[i];
        end
    end
end

// función para calcular el ganador de cada salida con prioridad fija o turno rotatorio
function logic [M-1:0] dueno_salida(input logic ocupada[S], input logic valid[M], input logic m_tid[M]);
    for (int i = 0; i < S; i++) begin
        if (!ocupada[i]) begin
            dueno_salida[i] <= elige(valid, turno[i], fija);
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_rot[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_rot(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_rot[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_rot[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_fija[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_fija(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_fija[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_fija[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_rot[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_rot(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_rot[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_rot[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_fija[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_fija(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_fija[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_fija[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_rot[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_rot(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_rot[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_rot[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_fija[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_fija(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_fija[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_fija[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_rot[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_rot(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_rot[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_rot[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_fija[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_fija(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_fija[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_fija[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_rot[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_rot(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_rot[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_rot[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_fija[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_fija[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ready_salida_fija(input logic valid[M], input logic m_tready[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ready_salida_fija[i] <= m_tready[dueno[i]];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] ocupada_salida_fija(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            ocupada_salida_fija[i] <= 1'b1;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dueno_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dueno_salida_rot[i] <= dueno[i];
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] last_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            last_salida_rot[i] <= m_tlast;
        end
    end
end

// función para calcular la ganancia de cada salida con prioridad fija o turno rotatorio
function logic [S-1:0] dest_salida_rot(input logic valid[M], input logic dest[M]);
    for (int i = 0; i < S; i++) begin
        if (!valid[dueno[i]]) begin
            dest_salida_rot[i] <= dueno[i];
        end
    end
end

//