// Módulo arbitro
module arbitro(
    input clk,
    input rst,
    input [N-1:0] req,
    output reg [N-1:0] gnt,
    output reg ptr
);

reg [2*N-1:0] racha;
reg [3:0] idx;

always @(posedge clk) begin
    if (rst) begin
        ptr <= 0;
        gnt <= 0;
        racha <= 0;
    end else begin
        // Busca la primera petición activa en orden circular
        idx <= 0;
        for (int i = N-1; i >= 0; i--) begin
            if ((req >> i) & 1) begin
                idx <= i;
                break;
            end
        end

        // Gestionar el caso de que no haya peticiones activas
        if (idx == 0) begin
            gnt <= 0;
        end else begin
            // Incrementa la racha si todas las peticiones están activas
            if (req == (1 << N) - 1) begin
                racha <= racha + 1;
            end else begin
                racha <= 0;
            end

            // Gestionar el caso de mutante m4: la racha se congela si supera K4 ciclos seguidos con todas las peticiones activas
            if (racha >= K4) begin
                ptr <= ptr;
            end else begin
                // Incrementa el puntero en orden circular
                ptr <= (ptr + 1) % N;

                // Gestionar los casos de mutantes m1 y m3
                if (m1 || m3) begin
                    gnt <= 1 << idx;
                end else begin
                    gnt <= 1 << idx;
                end
            end
        end
    end
end

// Módulo arbitro_formal para SymbiYosys
module arbitro_formal(
    input clk,
    input rst,
    input [N-1:0] req,
    output reg [N-1:0] gnt,
    output reg ptr
);

property P1: 
    (|req[ptr]| == 1) || (!rst && |req| > 1);

property P2: 
    !(|gnt| > 1);

property P3: 
    !(rst && |req| > 0);

property P4: 
    !(|req| == N && ptr == (N-1));

endmodule
