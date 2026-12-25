// Módulo Sigmoide con latencia de 3 ciclos y tres etapas
module sigmoide(
    input clk, rst,
    input signed [11:0] a,
    output reg signed [7:0] y,
    output reg val_sal
);

reg signed [15:0] k, f;
reg signed [16:0] v;

// Etapa 1: Obtener k y f de la entrada a
always @(posedge clk or posedge rst)
if (rst) begin
    k <= 0;
    f <= 0;
end else if (a != 0) begin
    k <= (a + 2048) >> 8;
    f <= a & 255;
end

// Etapa 2: Obtener v de la tabla c y d
always @(posedge clk or posedge rst)
if (rst) begin
    v <= 0;
end else if (k != 0) begin
    // Leer datos de ROM
    reg [7:0] c_rom, d_rom;
    assign c_rom = {8'h00, base_hex};
    assign d_rom = {8'ff, pendiente_hex};
    
    // Obtener v de la tabla c y d
    v <= (c_rom[k] + ((d_rom[k] * f) >> 8));
end

// Etapa 3: Saturar v a 255 y obtener y
always @(posedge clk or posedge rst)
if (rst) begin
    y <= 0;
    val_sal <= 0;
end else if (v != 0) begin
    // Saturar v a 255
    y <= ($signed((v + 128) >> 8) < 256 ? $signed((v + 128) >> 8) : 255);
    
    // Obtener salidad val_sal
    val_sal <= ((y == 255) ? 1 : 0);
end

endmodule

// Módulo ROM para almacenar tablas c y d
module rom(
    input clk,
    output reg [7:0] base_hex, pendiente_hex
);

initial begin
    base_hex = 8'h00;
    pendiente_hex = 8'ff;
end

always @(posedge clk)
begin
    case (base_hex[7:4])
        4'b0000: base_hex <= {8'h00, base_hex[3:0]};
        default: base_hex <= {8'hff, pendiente_hex};
    endcase
end

endmodule

// Módulo de prueba
module testbench();
reg clk, rst;
reg signed [11:0] a;

wire signed [7:0] y_sigmoide;
wire val_sal_sigmoide;

sigmoide u_sigmoide(
    .clk(clk),
    .rst(rst),
    .a(a),
    .y(y_sigmoide),
    .val_sal(val_sal_sigmoide)
);

initial begin
    clk = 0;
    rst = 1;
    
    // Inicializar ROM
    base_hex <= 8'h00;
    pendiente_hex <= 8'ff;
    
    #10
    rst = 0;
    
    // Simular entrada a y verificar salida y
    for (int i = 0; i < 4096; i++) begin
        a <= {i[11:0], 12'b000};
        
        #3
        assert(y_sigmoide == sigmoide(a));
        
        #1
        clk <= ~clk;
    end
    
    // Verificar error de cálculo
    for (int i = 0; i < 4096; i++) begin
        a <= {i[11:0], 12'b000};
        
        #3
        assert(y_sigmoide == sigmoide(a));
        
        #1
        clk <= ~clk;
    end
    
end

// Función Sigmoide
function signed [7:0] func_sigmoide;
input signed [11:0] a;

reg signed [15:0] k, f;
reg signed [16:0] v;

k = (a + 2048) >> 8;
f = a & 255;

// Leer datos de ROM
reg [7:0] c_rom, d_rom;
assign c_rom = {8'h00, base_hex};
assign d_rom = {8'ff, pendiente_hex};

v = (c_rom[k] + ((d_rom[k] * f) >> 8));

func_sigmoide = ($signed((v + 128) >> 8) < 256 ? $signed((v + 128) >> 8) : 255);

endfunction

initial begin
    // Verificar error de cálculo
    for (int i = 0; i < 4096; i++) begin
        a <= {i[11:0], 12'b000};
        
        #3
        assert(y_sigmoide == func_sigmoide(a));
        
        #1
        clk <= ~clk;
    end
    
end

endmodule
