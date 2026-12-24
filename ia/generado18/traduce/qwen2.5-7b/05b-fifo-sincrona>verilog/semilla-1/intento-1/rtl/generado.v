module fifo_sincrona #
  (
   parameter W = 8, 
   parameter AW = 4
   ) 
  (
   input clk,
   input rst,
   input esc,
   input [W-1:0] din,
   input lee,
   output reg [W-1:0] dout,
   output reg valido,
   output reg llena,
   output reg vacia,
   output reg [AW+2:0] ocupacion
   );
   
   reg [AW+2:0] pe, pl;
   reg e, l, ll;

   always @(posedge clk or posedge rst) begin
     if (rst) begin
       pe <= 3'b000;
       pl <= 3'b000;
       valido <= 1'b0;
     end else begin
       pe <= pe + (e ? 4'd1 : 0);
       pl <= pl + (l ? 4'd1 : 0);
       valido <= l;
     end
   end

   always @(posedge clk) begin
     if (esc && !ll) begin
       mem[pe] <= din;
     end
     if (lee && !valido) begin
       dout <= mem[pl];
     end
   end

   assign vacia = pe == pl;
   assign llena = {1'b0, pl} == pe;
   assign ocupacion = pe - pl;

endmodule

// Memoria FIFO
reg [W-1:0] mem [2**AW-1:0];
initial $readmemh("fichero.hex", mem);
