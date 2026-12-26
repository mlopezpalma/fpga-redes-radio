module ram #(parameter AW=10, W=16) (
  input clk,
  input rst,

  // escritura
  input we,
  input [AW-1:0] waddr,
  input [W-1:0] wdata,

  // lectura
  input re,
  input [AW-1:0] raddr,

  output reg rval,   // valor de la salida actual (X si no se lee nada)
  output wire [W-1:0] rdataval  // dato leído (ahora es un registro y conexión a una salida)
);

reg [AW-1:0] addr_reg;
reg [W-1:0] data_reg;

always @(posedge clk) begin
  if (rst) begin
    addr_reg <= 0;
    data_reg <= 0;
    rval <= 1'b0; // no válida la lectura al inicio
  end else begin
    if (we) begin
      addr_reg <= waddr;
      data_reg <= wdata;
    end
    if (re && addr_reg == raddr) begin
      rval <= 1'b1; // válida la lectura
      data_reg <= wdata; // dato leído es el último escrito en esa dirección
    end
  end
end

assign rdataval = data_reg;

endmodule
