module acelerador_sat (
  input logic clk,
  input logic rst,

  // Wishbone B4 clásico
  input  wire wb_cyc_i,
  input  wire wb_stb_i,
  input  wire [7:0] wb_we_i,  // solo bits de escritura que se pueden usar
  input  wire [2:0] wb_adr_i,
  output logic wb_dat_o,
  output logic [7:0] wb_sel_i,
  output wire wb_ack_o,

  // Salidas
  output logic signed [31:0] acc,
  output logic signed [31:0] n,
  output logic signed [31:0] despl,
  output logic signed [31:0] res
);

// Registros internos
logic signed [31:0] a, b;
logic signed [31:0] producto_escalar_temp; // Cambio de nombre para evitar conflicto
logic signed [31:0] acc_reg;

always_ff @(posedge clk or posedge rst) begin
  if (rst) begin
    acc_reg <= 32'd0;
  end else begin
    if (wb_cyc_i && wb_stb_i && wb_adr_i == 3'b001) begin
      // B suma a ACC el producto escalar de A y B
      producto_escalar_temp <= {a[3], a[2], a[1], a[0]} * b;
      acc_reg <= min(max(acc_reg + producto_escalar_temp, -2**31), 2**31 - 1);
    end else if (wb_cyc_i && wb_stb_i && wb_adr_i == 3'b010) begin
      // N incrementa en 1
      n <= n + 32'd1;
    end else if (wb_cyc_i && wb_stb_i && wb_adr_i == 3'b011) begin
      // DESPL se actualiza
      despl <= wb_dat_i[31:24];
    end
  end
end

// Comportamiento en función de la operación
always_comb begin
  case (wb_adr_i)
    3'b000: wb_ack_o = 1'b1; // ID no afecta el comportamiento
    3'b001: wb_dat_o = acc_reg;
    3'b010: wb_dat_o = n;
    3'b011: wb_dat_o = despl;
    default: wb_ack_o = 1'b0;
  endcase
end

// Acceso a los registros de A y B
always_comb begin
  case (wb_adr_i)
    3'b010: a <= mezcla(a, wb_dat_i, wb_sel_i);
    3'b011: b <= mezcla(b, wb_dat_i, wb_sel_i);
    default: ;
  endcase
end

// Comportamiento en función de la operación
always_comb begin
  case (wb_adr_i)
    3'b000: ; // ID no afecta el comportamiento
    3'b001: ; // B suma a ACC el producto escalar de A y B
    3'b010: ; // N incrementa en 1
    3'b011: ; // DESPL se actualiza
    default: ;
  endcase

  case (wb_adr_i)
    3'b000: wb_ack_o = 1'b1; // ID no afecta el comportamiento
    3'b001: wb_dat_o = acc_reg;
    3'b010: wb_dat_o = n;
    3'b011: wb_dat_o = despl;
    default: wb_ack_o = 1'b0;
  endcase
end

// Funciones auxiliares
function logic signed [31:0] mezcla(logic signed [31:0] viejo, logic signed [31:0] nuevo, logic [7:0] sel);
  logic signed [31:0] m = {sel[3], sel[2], sel[1], sel[0]} << 24;
  return (viejo & ~m | nuevo & m) & 32'hFFFF_FFFF;
endfunction

// Función auxiliar para producto escalar
function logic signed [31:0] producto_escalar(logic signed [31:0] a, logic signed [31:0] b);
  logic signed [31:0] v = {a[3], a[2], a[1], a[0]} << 24;
  return (v * b) >> 8;
endfunction

// Función auxiliar para relu
function logic signed [7:0] relu(logic signed [31:0] acc, logic [5:0] despl);
  return min(max(acc >> despl, 0), 127);
endfunction

endmodule
