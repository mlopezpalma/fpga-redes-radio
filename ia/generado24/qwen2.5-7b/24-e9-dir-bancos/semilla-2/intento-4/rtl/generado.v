module sdram_bancos (
    input wire clk,
    input wire rst_n,
    input wire pet_val,
    output reg pet_listo,
    input wire pet_esc,
    input wire [21:0] pet_dir,
    input wire [31:0] pet_dato,
    output reg [31:0] lec_dato
);

parameter BANCOS = 4;
parameter FILAS = 2048;
parameter COLUMNAS = 256;
parameter ANCHO = 32;

reg [9:0] fila, columna, banco;
wire [31:0] dir;

// Inicialización de variables
initial begin
    fila <= 10'b0;
    columna <= 8'b0;
    banco <= 2'b0;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        fila <= 10'b0;
        columna <= 8'b0;
        banco <= 2'b0;
        pet_listo <= 1'b0;
    end else if (pet_val && pet_esc) begin
        fila <= pet_dir[31:22];
        columna <= pet_dir[21:14];
        banco <= pet_dir[13:12];
    end else if (pet_val && !pet_listo) begin
        case ({fila, banco})
            12'b0 : pet_listo <= 1'b0; // tINIT
            12'b1000_0000_0000 : pet_listo <= 1'b0; // tRCD
            12'b1000_0000_0001 : pet_listo <= 1'b0; // tRP
            12'b1000_0001_0000 : pet_listo <= 1'b0; // tRAS
            12'b1000_0001_0001 : pet_listo <= 1'b0; // tRFC
            default : pet_listo <= 1'b1;
        endcase
    end else if (pet_val && pet_listo) begin
        case ({fila, banco})
            12'b0 : pet_listo <= 1'b1; // tINIT
            12'b1000_0000_0000 : pet_listo <= 1'b1; // tRCD
            12'b1000_0000_0001 : pet_listo <= 1'b1; // tRP
            12'b1000_0001_0000 : pet_listo <= 1'b1; // tRAS
            12'b1000_0001_0001 : pet_listo <= 1'b1; // tRFC
            default : begin
                if (ciclo == 32'd63999) pet_listo <= 1'b1;
                else ciclo <= ciclo + 1;
            end
        endcase
    end
end

reg [31:0] datos[FILAS*ANCHO*BANCOS];

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        fila <= 10'b0;
        columna <= 8'b0;
        banco <= 2'b0;
        pet_listo <= 1'b0;
    end else if (pet_val && !pet_esc) begin
        lec_dato <= datos[dir];
    end else if (pet_val && pet_esc) begin
        datos[dir] <= pet_dato;
    end
end

reg [31:0] ciclo;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        ciclo <= 0;
    end else if (pet_val && !pet_listo) begin
        case ({fila, banco})
            12'b0 : ciclo <= 32'd64000; // tINIT
            12'b1000_0000_0000 : ciclo <= 32'd576; // tRCD
            12'b1000_0000_0001 : ciclo <= 32'd576; // tRP
            12'b1000_0001_0000 : ciclo <= 32'd1440; // tRAS
            12'b1000_0001_0001 : ciclo <= 32'd2288; // tRFC
            default : begin
                if (ciclo == 32'd63999) pet_listo <= 1'b1;
                else ciclo <= ciclo + 1;
            end
        endcase
    end
end

initial begin
    $dumpfile("sdram_bancos.vcd");
    $dumpvars(0, sdram_bancos);
end

endmodule
