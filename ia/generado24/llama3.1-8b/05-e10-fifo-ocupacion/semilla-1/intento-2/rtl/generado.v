module fifo_ocupacion #(
  parameter W = 8,
  parameter AW = 4
) (
  input wire wclk,        // reloj de escritura
  input wire wrst,        // reset de escritura
  input wire esc,         // solicitud de escritura
  input wire [W-1:0] din, // dato a escribir
  output reg llena,       // FIFO llena
  output wire rclk,       // reloj de lectura
  output wire rrst,       // reset de lectura
  input wire lee,         // solicitud de lectura
  output reg [W-1:0] dout,// dato leído
  output reg valido,     // válido (hay datos en la FIFO)
  output reg vacia,      // vacía (no hay datos en la FIFO)
  output reg ocup_l       // ocupación registrada de la FIFO
);

// escritura
reg [AW-1:0] be, ge;
reg lleno;

always @(posedge wclk) begin
  if (~wrst) begin
    be <= 0;
    ge <= 0;
    lleno <= 0;
  end else begin
    if (esc && ~lleno) begin
      din <= din; // sincronización de din
      be <= (be + 1) % ((2 << AW) - 1);
      ge <= gray(be);
      lleno <= lleno_si(ge, gl2);
    end else begin
      gl2 <= gl1;
      gl1 <= gl;
      be <= (be + 1) % ((2 << AW) - 1);
      ge <= gray(be);
    end
  end
end

// lectura
reg [AW-1:0] bl, gl;
reg vacio;

always @(posedge rclk) begin
  if (~rrst) begin
    bl <= 0;
    gl <= 0;
    vacio <= 1;
    valido <= 0;
    ocup_l <= 0;
  end else begin
    if (lee && ~vacio) begin
      dout <= din; // sincronización de dout
      bl <= (bl + 1) % ((2 << AW) - 1);
      gl <= gray(bl);
      vacio <= (gl == ge2);
      ocup_l <= (de_gray(ge2) - bl) % ((2 << AW) - 1);
    end else begin
      ge2 <= ge1;
      ge1 <= ge;
      bl <= (bl + 1) % ((2 << AW) - 1);
      gl <= gray(bl);
      valido <= lee;
    end
  end
end

// ocupación registrada de la FIFO
always @(posedge rclk) begin
  if (~rrst || ~vacio) begin
    ocup_l <= 0;
  end else begin
    ocup_l <= (de_gray(gl) - bl) % ((2 << AW) - 1);
  end
end

// función de Gray a binario
function [AW-1:0] gray_to_bin;
input [AW-1:0] g;
begin
  gray_to_bin = 0;
  for (i = 0; i < AW; i++) begin
    if (g[i]) begin
      gray_to_bin = gray_to_bin | (1 << (AW - i - 1));
    end
  end
end
endfunction

// función de Gray a binario directa
function [AW-1:0] de_gray;
input [AW-1:0] g;
begin
  de_gray = 0;
  for (i = AW-1; i >= 0; i--) begin
    de_gray = de_gray | ((g[i] ? (1 << (AW - i - 1)) : 0) ^ (de_gray));
  end
end
endfunction

// función de lleno si
function [AW-1:0] lleno_si;
input [AW-1:0] g, gl;
begin
  lleno_si = (g == gl) ^ ((3 << (AW - 1)));
end
endfunction

assign rclk = ~wclk; // asincronismo entre relojes
assign rrst = wrst;

endmodule
