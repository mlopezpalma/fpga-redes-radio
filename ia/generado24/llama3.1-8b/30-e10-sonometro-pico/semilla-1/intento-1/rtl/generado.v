// Sonometro de 30c con una salida más, pico
module sonometro_pico #(parameter W = 16, parameter K = 12)(
    input clk,
    input rst,
    input signed [W-1:0] x,
    output reg signed [W-1:0] x_val,
    input signed [W-1:0] nivel,
    output reg signed [W-1:0] pico,
    output reg signed [15:0] nivel_val
);

reg [S-1:0] lr;
reg [$clog2(64)-1:0] m, e;

// Conversor a dB (log2 por el uno más alto y una tabla de 64 entradas con 8 bits fraccionarios)
wire signed [15:0] db;
integer i;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        lr <= 'b0;
        m <= 'b0;
        e <= 'b0;
    end else begin
        lr <= {lr[W-1], x[W-1]};
        m <= m << 1 | x[K];
        e <= e + 1;
        
        if (e == W) begin
            db <= a_db(lr, K+2*W-3);
            pico <= signed'(db[W-1:0]);
            
            lr <= 'b0;
            m <= 'b0;
            e <= 'b0;
        end
    end
end

// Niveles de 30c con una salida más, pico
reg [W-1:0] niveles_db;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        niveles_db <= 'b0;
    end else begin
        niveles_db <= niveles_db << 1 | x[K];
        
        if (e == W) begin
            niveles_db[W-1:K] <= db;
            
            lr <= 'b0;
            m <= 'b0;
            e <= 'b0;
        end
    end
end

// Modelo de la solución en el banco
reg [W-1:0] modelo;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        modelo <= 'b0;
    end else begin
        modelo <= {modelo[W-1], x[W-1]};
        
        if (e == W) begin
            modele[W-1:K] <= pico - nivel;
            
            lr <= 'b0;
            m <= 'b0;
            e <= 'b0;
        end
    end
end

// Compara bit a bit con el modelo y comprueba que en un seno pico − nivel = 3,01 dB
reg [W-1:0] diferencia;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        diferencia <= 'b0;
    end else begin
        diferencia <= pico - nivel;
        
        if (e == W) begin
            assert(diferencia[W-1:K] === 3'b010);
            
            lr <= 'b0;
            m <= 'b0;
            e <= 'b0;
        end
    end
end

// Niveles de 30c con una salida más, pico en 1/16 dB
reg [W-1:0] niveles_db_16;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        niveles_db_16 <= 'b0;
    end else begin
        niveles_db_16 <= niveles_db << 4;
        
        if (e == W) begin
            niveles_db_16[W-1:K] <= db >> 4;
            
            lr <= 'b0;
            m <= 'b0;
            e <= 'b0;
        end
    end
end

// Salida del nivel en 1/16 dB
assign nivel_val = niveles_db_16[K+2*W-3];

endmodule

// Conversor a dB (log2 por el uno más alto y una tabla de 64 entradas con 8 bits fraccionarios)
function [15:0] a_db;
    input signed [31:0] s, ofs;
    input [1:0] a;

    e = s.bit_length() - 1 if (s != 'b0) else 0;
    norm = (s << (a - 1 - e)) & ((1 << a) - 1) if (s != 'b0) else 'b0;
    m = (norm >> (a - 1 - T)) & ((1 << T) - 1);
    lr = (e << F) + tabla()[m] - (ofs << F);
    return (lr * C + (1 << (S-1))) >> S;
endfunction

// Tabla de dB
function [7:0] tabla;
    input [5:0] t, f;

    return [round(2 ** f * log2(1 + (i + 0.5) / 2 ** t)) for i in range(2 ** t)];
endfunction

// Niveles de 30c con una salida más, pico
function [(W-1:0), (W-1:0)] niveles;
    input signed [31:0] xs, w, k;

    n = 1 << k;
    sal = [];
    for i in range(0, len(xs) - n + 1, n):
        v = xs[i:i + n];
        sal.append((a_db(sum(x * x for x in v), k+2*w-3), a_db(max(x * x for x in v), 2*w-3)));
    return sal;
endfunction
