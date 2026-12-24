module acelerador_wb(
  input  wire clk,
  input  wire rst,

  // Esclavo Wishbone B4 clásico de 32 bits
  output reg [31:0] wb_dat_o,
  output reg [1:0] wb_sel_i,  // Se puede escribir un byte a la vez
  output reg [3:0] wb_adr_i,   // Dirección de palabra (0-7)
  input  wire wb_cyc_i,
  input  wire wb_stb_i,
  input  wire wb_we_i,

  output reg wb_ack_o,

  // Registros del acelerador
  output [31:0] p_val,
  output [31:0] acc,
  output [3:0] n,
  output [4:0] despl,
  output [7:0] res
);

reg [31:0] a, b;  // Cada uno de cuatro int8
reg [31:0] pa, pb;  // Paquetes de cuatro bytes
reg [3:0] sel;     // Byte seleccionado (0-3)
reg [4:0] despl_reg;  // DESPL registrado

wire [31:0] MASCARA = 32'hFFFF_FFFF;

function mezcla;
input [31:0] viejo, nuevo;
input [3:0] sel;
begin
  reg [3:0] m = 0;
  for (int i = 0; i < 4; i++) begin
    if (sel[i]) begin
      m |= 1 << (8 * i);
    end
  end
  mezcla = (viejo & ~m | nuevo & m) & MASCARA;
end

function producto;
input [31:0] a, b;
begin
  reg [3:0] carriles_a, carriles_b;
  carriles_a[0] = a[7];
  carriles_a[1] = a[15];
  carriles_a[2] = a[23];
  carriles_a[3] = a[31];
  carriles_b[0] = b[7];
  carriles_b[1] = b[15];
  carriles_b[2] = b[23];
  carriles_b[3] = b[31];
  producto = (carriles_a[0]*carriles_b[0] + carriles_a[1]*carriles_b[1] +
              carriles_a[2]*carriles_b[2] + carriles_a[3]*carriles_b[3]) & MASCARA;
end

function relu8;
input [31:0] acc, despl;
begin
  reg [4:0] v = (acc >> despl) & 7'd127;
  relu8 = v;
end

always @(posedge clk) begin
  if (rst) begin
    wb_ack_o <= 1'b0;
    wb_dat_o <= 32'h00000000;
    a <= 32'h00000000;
    b <= 32'h00000000;
    pa <= 32'h00000000;
    pb <= 32'h00000000;
    sel <= 4'd0;
    despl_reg <= 5'd0;
    n <= 4'd0;
    acc <= 32'h00000000;
    p_val <= 32'h00000000;
    res <= 8'd0;
  end else begin
    wb_ack_o <= 1'b0;
    if (wb_cyc_i && wb_stb_i) begin
      case (wb_adr_i)
        4'd2: begin
          // A = mezcla(a, dato, sel)
          a <= mezcla(a, wb_dat_i, sel);
        end
        4'd3: begin
          // B = mezcla(b, dato, sel) y acc += producto(A, B)
          b <= mezcla(b, wb_dat_i, sel);
          acc <= (acc + producto(pa, pb)) & MASCARA;
          n <= (n + 1) & MASCARA;
        end
        4'd6: begin
          // DESPL = dato & 0x1F
          despl_reg <= wb_dat_i & 5'h1F;
        end
      endcase
    end else if (wb_cyc_i && ~wb_stb_i) begin
      case (wb_adr_i)
        4'd2: begin
          // pa = mezcla(pa, dato, sel)
          pa <= mezcla(pa, wb_dat_i, sel);
        end
        4'd3: begin
          // pb = mezcla(pb, dato, sel) y acc += producto(pa, pb)
          pb <= mezcla(pb, wb_dat_i, sel);
          acc <= (acc + producto(pa, pb)) & MASCARA;
          n <= (n + 1) & MASCARA;
        end
      endcase
    end else begin
      // ACK registrado
      wb_ack_o <= 1'b1;
      case (wb_adr_i)
        4'd2: begin
          // a = pa
          a <= pa;
        end
        4'd3: begin
          // b = pb y acc += producto(pa, pb)
          b <= pb;
          acc <= (acc + producto(pa, pb)) & MASCARA;
          n <= (n + 1) & MASCARA;
        end
        4'd4: begin
          // p_val = acc
          p_val <= acc;
        end
        4'd5: begin
          // n = n
          n <= n;
        end
        4'd6: begin
          // despl = despl_reg
          despl <= despl_reg;
        end
        4'd7: begin
          // res = relu(acc, despl)
          res <= relu8(acc, despl);
        end
      endcase
    end
  end
end

endmodule
