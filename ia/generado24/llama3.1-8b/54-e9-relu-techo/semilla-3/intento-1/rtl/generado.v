module motor_techo(
  input  wire rst,
  input  wire cfg_we,
  input [11:0] cfg_dir,
  input [31:0] cfg_dato,
  output reg ent_val,
  output reg [8:P-1] ent_dato,
  output wire listo,
  output wire val_sal,
  output reg [3:0] clase,
  output reg [WA-1:0] punt,
  output wire mem_pide,
  output wire [AM-1:0] mem_dir,
  output wire [7:0] mem_lon,
  output wire mem_acepta,
  output wire mem_val,
  output reg [8:P-1] mem_dato
);

// Parámetros
parameter P = 16;
parameter NZ = 10;
parameter WA = 12;
parameter AM = 14;

// Registros
reg [31:0] a; // Salida de la capa actual

always @(posedge clk or posedge rst) begin
  if (rst) begin
    ent_val <= 1'b0;
    ent_dato <= {P{1'b0}};
    listo <= 1'b0;
    val_sal <= 1'b0;
    clase <= {4{1'b0}};
    punt <= WA{1'b0};
    mem_pide <= 1'b0;
    mem_dir <= AM{1'b0};
    mem_lon <= 8{1'b0};
    mem_acepta <= 1'b0;
    mem_val <= 1'b0;
    mem_dato <= {P{1'b0}};
  end else if (cfg_we) begin
    // Configuración de la capa actual
    a = cfg_dato >> cfg_dir;
    
    // ReLU recortada
    localparam techo = cfg_dato[31:24];
    a = (techo > 255) ? a : ((a >>> P[32-S]) & {P{1'b0}} | (a << NZ));
    
    // Actualización de los registros
    ent_val <= 1'b1;
    listo <= 1'b1;
    val_sal <= 1'b1;
    clase <= {4{(a[WA-1:WA-4])}};
    punt <= WA{(a[WA-1:0])};
    
    // Memoria externa
    mem_pide <= 1'b1;
    mem_dir <= cfg_dir;
    mem_lon <= NZ{1'b1};
    mem_acepta <= 1'b1;
    mem_val <= a[NZ-1];
    mem_dato <= {P{(a >> NZ) & {(1 << P)-1}}};
    
    // Actualización de la salida
    ent_dato <= {P{(a >>> NZ)}};
  end
end

// Salida del motor
assign listo = ent_val;
assign val_sal = ent_val;

endmodule
