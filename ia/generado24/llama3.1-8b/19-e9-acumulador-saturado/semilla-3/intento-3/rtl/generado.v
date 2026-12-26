module acelerador_sat (
  input logic clk,
  input logic rst,

  // Wishbone B4 clásico de 19a
  input wire wb_cyc_i,
  input wire wb_stb_i,
  input wire wb_we_i,
  input wire [2:0] wb_adr_i,
  input wire wb_sel_i,
  input wire [31:0] wb_dat_i,

  output reg [31:0] wb_dat_o,
  output reg wb_ack_o
);

// Mapa de registros
localparam ID = 32'h19A00100;
localparam CTRL = 1;
localparam A = 2;
localparam B = 3;
localparam ACC = 4;
localparam N = 5;
localparam DESPL = 6;
localparam RES = 7;

// Registro de control
reg [31:0] ctrl;

// Registros de datos
reg [31:0] a, b, acc, n, despl;

// ReLU y recuantización a int8
function [7:0] relu8 (
  input [31:0] v,
  input [4:0] despl
);
  return $signed({v[despl+4-1:despl]}) > 0 ? {v[4+:8]} : 8'd127;
endfunction

// Función de mezcla para los registros a y b
function [31:0] mezcla (
  input [31:0] viejo,
  input [31:0] nuevo,
  input wire [3:0] sel
);
  localparam MASCARA = 32'hFFFF_FFFF;
  return {MASCARA & (sel ? nuevo : viejo)};
endfunction

// Función de producto escalar para el registro ACC
function [31:0] producto (
  input [31:0] a,
  input [31:0] b
);
  localparam CARRELES = 4;
  reg [7:0] carriles_a[CARRILES-1:0];
  reg [7:0] carriles_b[CARRILES-1:0];

  // Obtener los cuatro int8 de a y b
  carriles_a = {a[23:16], a[15:8], a[7:0]};
  carriles_b = {b[23:16], b[15:8], b[7:0]};

  // Calcular el producto escalar
  return $signed({carriles_a[0]*carriles_b[0],
                  carriles_a[1]*carriles_b[1],
                  carriles_a[2]*carriles_b[2],
                  carriles_a[3]*carriles_b[3]}) >> 31;
endfunction

// Comportamiento del acelerador
always @(posedge clk) begin
  if (rst) begin
    ctrl <= 0;
    a <= 0;
    b <= 0;
    acc <= 0;
    n <= 0;
    despl <= 0;
  end else begin
    // Escribir datos en los registros A y B
    case (wb_adr_i)
      A: a <= mezcla(a, wb_dat_i, wb_sel_i);
      B: b <= mezcla(b, wb_dat_i, wb_sel_i);
      default:;
    endcase

    // Calcular el producto escalar para ACC
    if (wb_adr_i == 3) begin
      acc <= min(max(acc + producto(a, b), -2**31), 2**31 - 1) & 32'hFFFF_FFFF;
      n <= (n + 1) & 32'hFFFF_FFFF;
    end

    // Leer datos de los registros A y B
    case (wb_adr_i)
      2: wb_dat_o <= a;
      3: wb_dat_o <= b;
      default:;
    endcase
  end
end

// Comportamiento del Wishbone
always @(posedge clk) begin
  if (!rst) begin
    if (wb_cyc_i && wb_stb_i) begin
      case (wb_adr_i)
        A: a <= mezcla(a, wb_dat_i, wb_sel_i);
        B: b <= mezcla(b, wb_dat_i, wb_sel_i);
        3: acc <= min(max(acc + producto(a, b), -2**31), 2**31 - 1) & 32'hFFFF_FFFF;
        N: n <= (n + 1) & 32'hFFFF_FFFF;
        DESPL: despl <= wb_dat_i[4+:5];
        default:;
      endcase
      wb_ack_o <= 1'b1;
    end else begin
      wb_ack_o <= 1'b0;
    end
  end
end

// Comportamiento de los registros
always @(posedge clk) begin
  if (wb_adr_i == ACC) begin
    acc <= min(max(acc + producto(a, b), -2**31), 2**31 - 1) & 32'hFFFF_FFFF;
    n <= (n + 1) & 32'hFFFF_FFFF;
  end
end

// Comportamiento de los registros ACC y N
always @(posedge clk) begin
  if (wb_adr_i == ACC) begin
    acc <= min(max(acc + producto(a, b), -2**31), 2**31 - 1) & 32'hFFFF_FFFF;
    n <= (n + 1) & 32'hFFFF_FFFF;
  end
end

endmodule
