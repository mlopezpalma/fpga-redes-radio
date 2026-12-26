module sigmoide (
  input  wire clk,
  input  wire rst,
  input  wire [12:0] val, // Q4.8 con signo de 12 bits
  input  wire [11:0] a,   // Q4.8 con signo de 12 bits
  output wire [7:0] y,    // σ en unidades de 1/256
  output wire [3:0] val_sal // valor saliente (3 etapas)
);

// Tablas ROM
reg [19:0] base [16:0]; // base.hex
reg [15:0] pendiente [16:0]; // pendiente.hex

initial begin
  $readmemh("base.hex", base);
  $readmemh("pendiente.hex", pendiente);
end

// Comportamiento del módulo
always @(posedge clk) begin
  if (rst) begin
    val_sal <= 4'b0000;
  end else begin
    // Latencia de 3 etapas
    case (val[11:8])
      4'h0: begin
        y <= base[a];
        val_sal <= {base[a+1], base[a+2], base[a+3]};
      end
      4'h1: begin
        y <= base[a] + ((pendiente[a] * (val[7:0])) >> 8);
        val_sal <= {base[a+1] + ((pendiente[a+1] * (val[7:0])) >> 8),
                    base[a+2] + ((pendiente[a+2] * (val[7:0])) >> 8),
                    base[a+3] + ((pendiente[a+3] * (val[7:0])) >> 8)};
      end
      default: begin
        y <= 'bz;
        val_sal <= 'bz;
      end
    endcase
  end
end

// Limitador de salida
always @(posedge clk) begin
  if (rst) begin
    y <= 8'h00;
  end else begin
    y <= min((y + 128) >> 8, 255);
  end
end

endmodule
