module acelerador_wb (
  input  wire clk,
  input  wire rst,

  output reg [31:0] wb_dat_o,
  output reg       wb_ack_o,

  input  wire [31:0] wb_adr_i,
  input  wire        wb_cyc_i,
  input  wire        wb_stb_i,
  input  wire        wb_we_i,
  input  wire [31:0] wb_sel_i,
  input  wire [31:0] wb_dat_i
);

reg [2:0] adr;
reg [3:0] sel;
reg [31:0] a, b, acc, n, despl;

always @(posedge clk) begin
  if (rst) begin
    adr <= 0;
    sel <= 4'hF;
    a <= 32'd0;
    b <= 32'd0;
    acc <= 32'd0;
    n <= 32'd0;
    despl <= 5'd0;
  end else begin
    if (wb_cyc_i && wb_stb_i) begin
      case (adr)
        3'b000: // ID, valores tras el reset y registros que se leen como cero
          wb_ack_o <= 1'b0;
        3'b001: // CTRL (escribir el bit 0 con wb_sel_i[0] borra ACC y N; se lee 0)
          if (wb_we_i && wb_sel_i[0]) begin
            acc <= 32'd0;
            n <= 32'd0;
          end else begin
            wb_ack_o <= ~wb_stb_i & wb_cyc_i;
          end
        3'b010: // A, cuatro int8 con wb_sel_i por byte
          a <= mezcla(a, wb_dat_i, sel);
        3'b011: // B, ídem, y escribirlo suma a ACC A0·B0+A1·B1+A2·B2+A3·B3 con signo
          b <= mezcla(b, wb_dat_i, sel);
          acc <= (acc + producto(a, b)) & MASCARA;
          n <= (n + 1) & MASCARA;
        3'b100: // ACC; borrar tiene prioridad
          if (wb_we_i && wb_sel_i[0]) begin
            acc <= 32'd0;
            n <= 32'd0;
          end else begin
            wb_ack_o <= ~wb_stb_i & wb_cyc_i;
          end
        3'b101: // N, número de escrituras de B; DESPL (bits 4:0, solo con wb_sel_i[0])
          if (wb_we_i && wb_sel_i[0]) begin
            despl <= wb_dat_i[4:0];
          end else begin
            wb_ack_o <= ~wb_stb_i & wb_cyc_i;
          end
        3'b110: // RES = min(max(ACC >>> DESPL, 0), 127): la ReLU con recuantización a int8 de una neurona
          wb_dat_o <= relu8(acc, despl);
          wb_ack_o <= ~wb_stb_i & wb_cyc_i;
      endcase
    end else begin
      wb_dat_o <= 32'd0;
      wb_ack_o <= 1'b0;
    end
  end
end

reg [31:0] producto (input reg [31:0] a, b);
assign producto = {a[7]? {a[15:8], a[23:16], a[31:24], a[3:0]} * b[7]? {b[15:8], b[23:16], b[31:24], b[3:0]}
                  : {a[15:8], a[23:16], a[31:24], a[3:0]} * b[7]? {b[15:8], b[23:16], b[31:24], b[3:0]};

reg [31:0] mezcla (input reg [31:0] viejo, nuevo, sel);
assign mezcla = sel[3]? (nuevo & ~(sel[2]? 1<<24 : 1<<16) | viejo & ~((sel[2]? 1<<24 : 1<<16)))
             : sel[2]? (nuevo & ~(sel[1]? 1<<8   : 1<<4  ) | viejo & ~((sel[1]? 1<<8   : 1<<4  )))
             : sel[1]? (nuevo & ~(sel[0]? 1<<0   : 1)   | viejo & ~((sel[0]? 1<<0   : 1)))

reg [31:0] relu8 (input reg [31:0] acc, despl);
assign relu8 = {acc[30], acc[29], acc[28], acc[27],
                acc[26], acc[25], acc[24], acc[23],
                acc[22], acc[21], acc[20], acc[19],
                acc[18], acc[17], acc[16], acc[15],
                0,      despl[4:0]};

endmodule
