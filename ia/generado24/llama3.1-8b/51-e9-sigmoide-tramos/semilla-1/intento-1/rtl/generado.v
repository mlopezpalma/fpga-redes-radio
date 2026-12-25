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
    reg [15:0] c_rom, d_rom;
    assign c_rom = {16'h0000, base_hex[15:0]};
    assign d_rom = {16'hffff, pendiente_hex[15:0]};
    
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
    y <= min((v + 128) >> 8, 255);
    
    // Obtener salidad val_sal
    val_sal <= ((y == 255) ? 1 : 0);
end

endmodule

// Módulo ROM para almacenar tablas c y d
module rom(
    input clk,
    input [15:0] addr,
    output reg [15:0] data
);

reg [19:0] base_hex, pendiente_hex;
initial begin
    base_hex = 20'h00000000;
    pendiente_hex = 16'hffff;
end

always @(posedge clk)
begin
    case (addr[15:8])
        8'h00: data <= {16'h0000, base_hex[15:0]};
        default: data <= {16'hffff, pendiente_hex[15:0]};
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
    base_hex = 20'h00000000;
    pendiente_hex = 16'hffff;
    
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

endmodule
