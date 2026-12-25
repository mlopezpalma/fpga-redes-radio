module sdram_contadores
#(
    parameter INTREFI = 15600, // tREFI in cycles (100 MHz)
    parameter INIT = 20000,    // tINIT in cycles (100 MHz)
    parameter TCK_MIN_CL2 = 10000, // minimum tCK for CL=2 (100 MHz)
    parameter TWR = 20000,     // tWR in cycles (100 MHz)
    parameter TRCD = 600000,   // tRCD in cycles (100 MHz)
    parameter TRP = 180000,    // tRP in cycles (100 MHz)
    parameter TRC = 420000,    // tRC in cycles (100 MHz)
    parameter TRAS = 600000,   // tRAS in cycles (100 MHz)
    parameter TRFC = 600000    // tRFC in cycles (100 MHz)
)(
    input clk,
    input rst,
    output reg [31:0] n_acierto,
    output reg [31:0] n_cerrado,
    output reg [31:0] n_conflicto,
    output reg [31:0] n_ciclos
);
    // Internal signals and logic here

    // Counter registers
    reg [31:0] aciertos;
    reg [31:0] cerrados;
    reg [31:0] conflictos;
    reg [31:0] ciclos;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            n_acierto <= 32'b0;
            n_cerrado <= 32'b0;
            n_conflicto <= 32'b0;
            n_ciclos <= 32'b0;
            aciertos <= 32'b0;
            cerrados <= 32'b0;
            conflictos <= 32'b0;
            ciclos <= 32'b0;
        end else begin
            // Increment the cycle counter for each clock edge
            n_ciclos <= n_ciclos + 1;

            // Example logic to increment counters (you need to replace these with actual conditions)
            if (/* some condition */) begin
                aciertos <= aciertos + 1;
            end

            if (/* some condition */) begin
                cerrados <= cerrados + 1;
            end

            if (/* some condition */) begin
                conflictos <= conflictos + 1;
            end
        end
    end
endmodule
