// sdram_ctrl.v (modificado)

module sdram_ctrl (
    input clk,
    input rst_n,

    // datos de entrada
    input [31:0] a,
    input [2:0] we,
    input cs_n,
    input ras_n,
    input cas_n,
    input ba,
    input [7:0] dqm,

    // datos de salida
    output reg [31:0] q,

    // contadores
    output reg [31:0] n_acierto,
    output reg [31:0] n_cerrado,
    output reg [31:0] n_conflicto,
    output reg [31:0] n_ciclos
);

reg [31:0] contar = 0;
reg [3:0] estado = 0;

always @(posedge clk) begin
    if (~rst_n)
        contador <= 0;
    else begin
        case (estado)
            4'd0: // NOP
                contador <= contador + 1; // no se cuenta nada
            4'd2: // ACT
                n_acierto <= n_acierto + 1;
            default: // READ, WRITE, PRE, REF, MRS
                if (cs_n)
                    contador <= contador + 1;
                else begin
                    case ({ras_n, cas_n, we})
                        4'b1100: // ACT
                            n_acierto <= n_acierto + 1; // o es un conflicto
                        4'b1010: // READ
                            n_acierto <= n_acierto + 1;
                        4'b1000: // WRITE
                            n_acierto <= n_acierto + 1;
                        4'b0110: // PRE
                            n_conflicto <= n_conflicto + 1; // o es un conflicto
                    endcase
                end
        endcase
    end

    if (n_ciclos != contador)
        n_ciclos <= contador;

end

// contadores de rendimiento
assign n_acierto = contar;
assign n_cerrado = 0; // no se cuenta en el modelo
assign n_conflicto = 0; // no se cuenta en el modelo
assign n_ciclos = contador;

endmodule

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

reg [3:0] estado = 0;
reg [31:0] contador = 0;

always @(posedge clk) begin
    if (~rst_n)
        contador <= 0;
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

            default: // READ, WRITE, PRE, REF, MRS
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
                        a <= contador + 32'h12345678; // ejemplo de dirección
                        we <= 3'b100;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= contador % 4;
                        dqm <= 8'b00000000;

                    4'b1000: // WRITE
                        a <= contador + 32'h12345678; // ejemplo de dirección
                        we <= 3'b101;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= contador % 4;
                        dqm <= 8'b00000000;

                    4'b0110: // PRE
                        a <= 32'h12345678; // ejemplo de dirección
                        we <= 3'b110;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= contador % 4;
                        dqm <= 8'b00000000;

                    default: // MRS, REF
                        a <= 32'h12345678; // ejemplo de dirección
                        we <= 3'b111;
                        cs_n <= 1'b0;
                        ras_n <= 1'b0;
                        cas_n <= 1'b1;
                        ba <= contador % 4;
                        dqm <= 8'b00000000;
                endcase
        endcase

        if (contador == n_ciclos)
            estado <= 4'd1; // ACT
    end

end

always @(posedge clk) begin
    if (~rst_n)
        contador <= 0;
    else
        contador <= contador + 1;

    if (contador >= n_acierto)
        q <= a;
end

endmodule

// sdram.v

module sdram (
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

sdram_ctrl u_sdram_ctrl (
    .clk(clk),
    .rst_n(rst_n),

    .a(a),
    .we(we),
    .cs_n(cs_n),
    .ras_n(ras_n),
    .cas_n(cas_n),
    .ba(ba),
    .dqm(dqm),

    // contadores de rendimiento
    .n_acierto(n_acierto),
    .n_cerrado(n_cerrado),
    .n_conflicto(n_conflicto),
    .n_ciclos(n_ciclos)
);

sdram_contadores u_sdram_contadores (
    .clk(clk),
    .rst_n(rst_n),

    // datos de entrada del controlador
    .a(a),
    .we(we),
    .cs_n(cs_n),
    .ras_n(ras_n),
    .cas_n(cas_n),
    .ba(ba),
    .dqm(dqm),

    // contadores de rendimiento
    .n_acierto(n_acierto),
    .n_cerrado(n_cerrado),
    .n_conflicto(n_conflicto),
    .n_ciclos(n_ciclos),

    // datos de salida del controlador
    .q(q)
);

endmodule
