module sdram_ctrl (
    input  wire clk,
    input  wire rst_n,

    // Control y datos del controlador
    output reg [23:0] cs_n,         // Chip Select (CS)
    output reg [1:0] ras_n,         // Row Address Strobe (RAS)
    output reg [1:0] cas_n,         // Column Address Strobe (CAS)
    output reg [1:0] we_n,          // Write Enable (WE)

    // Datos del controlador
    input  wire [31:0] ba,
    input  wire [21:0] a,

    // Dato de lectura o escritura
    input  wire [31:0] dq,

    // Control del refresco
    output reg t_ref_n,

    // Salidas para el modelo
    output reg n_acierto,         // Peticiones servidas sin ACT
    output reg n_cerrado,         // Peticiones que necesitaron ACT
    output reg n_conflicto,       // Peticiones que necesitaron PRE y ACT
    output reg [31:0] n_ciclos     // Ciclos en marcha

);

reg [3:0] t_act_cual;
reg [3:0] t_ref;
reg [3:0] t_mrs;
reg [3:0] t_lec;

wire pre, act, read, write, ref, mrs;
wire [21:0] dir_palabra;
wire [31:0] dato_leido;

// Contadores de peticiones
reg [23:0] n_aciertos;
reg [23:0] n_cerrados;
reg [23:0] n_conflictos;

initial begin
    cs_n = 1'b1;
    ras_n = 2'b00;
    cas_n = 2'b00;
    we_n = 2'b00;
    t_ref_n = 1'b0;
    n_acierto = 0;
    n_cerrado = 0;
    n_conflicto = 0;
    n_ciclos = 0;
end

// Procesamiento de peticiones
always @(posedge clk) begin
    // Leer el banco seleccionado
    dir_palabra = (ba[21:10] * 256 + ba[9:8]) * 256 + ba[7:0];

    case ({ras_n, cas_n, we_n})
        3'b001: begin      // ACT
            cs_n = 1'b0;
            ras_n = 2'b00;
            cas_n = 2'b00;
            t_act_cual = t_act_cual + 1;
            n_aciertos = n_aciertos + 1;
        end

        3'b011: begin      // READ
            cs_n = 1'b0;
            ras_n = 2'b01;
            cas_n = 2'b00;
            dato_leido = dq;
            t_lec = t_act_cual + 1;
            n_aciertos = n_aciertos + 1;
        end

        3'b010: begin      // WRITE
            cs_n = 1'b0;
            ras_n = 2'b01;
            cas_n = 2'b00;
            dato_leido = dq;
            t_lec = t_act_cual + 1;
            n_aciertos = n_aciertos + 1;
        end

        3'b100: begin      // PRE
            cs_n = 1'b0;
            ras_n = 2'b10;
            cas_n = 2'b00;
            t_ref = t_act_cual + 1;
            n_conflictos = n_conflictos + 1;
        end

        3'b000: begin      // REF
            cs_n = 1'b0;
            ras_n = 2'b00;
            cas_n = 2'b10;
            t_ref = t_act_cual + 1;
            n_aciertos = n_aciertos + 1;
        end

        default: begin
            // No hacer nada
        end
    endcase
end

// Actualizar contadores de peticiones
always @(posedge clk) begin
    if (pre) begin
        n_conflictos = n_conflictos + 1;
    elseif (act) begin
        n_cerrados = n_cerrados + 1;
    end
end

// Actualizar cuenta de ciclos en marcha
always @(posedge clk) begin
    n_ciclos = n_ciclos + 1;
end

// Refresco
always @(posedge clk) begin
    if (t_ref >= t_act_cual && !pre) begin
        t_ref_n = 1'b1;
    end else begin
        t_ref_n = 1'b0;
    end
end

// Dato de lectura o escritura
assign dato_leido = (read || write) ? dq : 32'h00000000;

// Salidas para el modelo
always @(posedge clk) begin
    n_acierto = (act && !pre && t_act_cual == t_ref) ? 1'b0 : n_aciertos;
    n_cerrado = (act && (t_act_cual - t_ref > 40)) ? 1'b1 : n_cerrados;
    n_conflicto = (pre && act && t_act_cual == t_ref) ? 1'b1 : n_conflictos;
end

// Salidas de 32 bits que cuentan desde el reset
always @(posedge clk) begin
    if (!rst_n) begin
        n_acierto <= 0;
        n_cerrado <= 0;
        n_conflicto <= 0;
        n_ciclos <= 0;
    end else begin
        n_acierto <= (act && !pre && t_act_cual == t_ref) ? 1'b0 : n_aciertos;
        n_cerrado <= (act && (t_act_cual - t_ref > 40)) ? 1'b1 : n_cerrados;
        n_conflicto <= (pre && act && t_act_cual == t_ref) ? 1'b1 : n_conflictos;
    end
end

assign pre = (ras_n == 2'b10);
assign act = (cas_n == 2'b00);
assign read = (we_n == 2'b01);
assign write = (we_n == 2'b10);
assign ref = (cas_n == 2'b10);

endmodule
