module fifo_sincrona #(
  parameter W = 8, 
  parameter AW = 4
) (
  input clk,
  input rst,
  input esc,
  input [W-1:0] din,
  input lee,
  output reg [W-1:0] dout,
  output reg valido,
  output reg llena,
  output reg vacia,
  output reg [AW+1:0] ocupacion
);
  localparam int AW_int = AW;
  reg [AW+AW-1:0] pe, pl;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      pe <= 0;
      pl <= 0;
      valido <= 0;
    end else begin
      pe <= pe + (esc & ~((pl == {{AW{1'b0}}, pl[AW_int-1:0]}) | (pe == pl))) ? 1 : 0;
      pl <= pl + (lee & ~((pe == {{AW{1'b0}}, pe[AW_int-1:0]}) | (pl == pe))) ? 1 : 0;
      valido <= (pe != pl) ? 1 : 0;
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      llena <= 0;
      vacia <= 1;
      ocupacion <= 0;
    end else begin
      llena <= (pe == {{AW{1'b0}}, pl[AW_int-1:0]}) ? 1 : 0;
      vacia <= (pe == pl) ? 1 : 0;
      if (valido)
        ocupacion <= pe - pl;
    end
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      dout <= 0;
    end else if (valido & lee) begin
      dout <= mem[pl[AW_int-1:0]];
    end
  end

  reg [W-1:0] mem [2**AW_int-1:0];

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      for (int i = 0; i < 2**AW_int; i = i + 1) begin
        mem[i] <= 0;
      end
    end else if ((esc & ~((pl == {{AW{1'b0}}, pl[AW_int-1:0]}) | (pe == pl)))) begin
      mem[pe[AW_int-1:0]] <= din;
    end
  end

endmodule
