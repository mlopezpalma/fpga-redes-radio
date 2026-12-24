module arbitro #(parameter N = 4)
    (
        input  logic clk,
        input  logic rst,
        input  logic [N-1:0] req,
        output logic [N-1:0] gnt
    );

    reg [N-1:0] ptr;
    reg [N-1:0] gnt_reg;

    always @(posedge clk)
        if (rst)
            ptr <= 0;
        else
            ptr <= (ptr + 1) % N; // Corregido para circularidad

    always @(posedge clk)
        if (rst)
            gnt_reg <= 0;
        else begin
            logic [N-1:0] idx;
            if (req == (1 << N) - 1) begin
                idx = ptr;
            end
            else begin
                for (int i = 0; i < N; i++) begin
                    if ((req >> i) & 1)
                        idx[i] = 1;
                end
                idx[ptr] = 1;
            end
            gnt_reg <= idx;
        end

    always @(posedge clk)
        gnt <= gnt_reg;

endmodule

// Módulo formal para probar las propiedades P1-P4
module arbitro_formal #(parameter N = 4)
    (
        input  logic clk,
        input  logic rst,
        input  logic [N-1:0] req,
        output logic [N-1:0] gnt
    );

    reg [N-1:0] ptr;
    reg [N-1:0] gnt_reg;

    always @(posedge clk)
        if (rst)
            ptr <= 0;
        else
            ptr <= (ptr + 1) % N; // Corregido para circularidad

    always @(posedge clk)
        if (rst)
            gnt_reg <= 0;
        else begin
            logic [N-1:0] idx;
            if (req == (1 << N) - 1) begin
                idx = ptr;
            end
            else begin
                for (int i = 0; i < N; i++) begin
                    if ((req >> i) & 1)
                        idx[i] = 1;
                end
                idx[ptr] = 1;
            end
            gnt_reg <= idx;
        end

    always @(posedge clk)
        gnt <= gnt_reg;

property P1: (req == 0) |-> (gnt == 0);
property P2: (req != 0) |-> (gnt != 0);
property P3: (req != 0 & gnt == 0) |-> (next req == 0 | next gnt == 1);
property P4: (req != 0 & gnt != 0) |-> (next req == 0 | next gnt == 0);

assert property(P1 & P2 & P3 & P4);

endmodule
