// sdram_contadores.v

module sdram_contadores (
    input clk,
    input rst_n,

    // datos de entrada del controlador
    output [31:0] a,
    output [2:0] we,
    output cs_n,
    output ras_n,
    output cas_n,
    output ba,
    output [7:0] dqm,

    // contadores de rendimiento
    input [31:0] n_acierto,
    input [31:0] n_cerrado,
    input [31:0] n_conflicto,
    input [31:0] n_ciclos,

    // datos de salida del controlador
    output reg [31:0] q
);

reg [3:0] estado = 4'd1; // ACT

always @(posedge clk) begin
    if (~rst_n)
        estado <= 4'd1;
    else begin
        case (estado)
            4'd1: // ACT
                a <= 32'h12345678; // ejemplo de dirección
                we <= 3'b111;
                cs_n <= 1'b0;
                ras_n <= 1'b0;
                cas_n <= 1'b1;
                ba <= 2'b00;
                dqm <= 8'b00000000;

            default: begin
                case ({ras_n, cas_n, we})
                    4'b1100: // ACT
                        a <= 32'h12345678; // ejemplo de dirección
                        we <= 3'b111;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= 2'b00;
                        dqm <= 8'b00000000;

                    4'b1010: // READ
                        a <= n_acierto + 32'h12345678; // ejemplo de dirección
                        we <= 3'b100;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= estado % 4;
                        dqm <= 8'b00000000;

                    4'b1000: // WRITE
                        a <= n_acierto + 32'h12345678; // ejemplo de dirección
                        we <= 3'b101;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= estado % 4;
                        dqm <= 8'b00000000;

                    default: begin
                        a <= 32'h12345678; // ejemplo de dirección
                        we <= 3'b111;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= estado % 4;
                        dqm <= 8'b00000000;
                    endcase
                endcase
            endcase
        end

        if (n_ciclos != contador)
            n_ciclos <= contador;

    end

    if (~rst_n)
        contador <= 0;
    else begin
        contador <= contador + 1;

        if (contador >= n_acierto)
            q <= a;
    end

end

reg [31:0] contador = 0;

endmodule
