module sigmoide (
  input  wire clk,
  input  wire rst,
  input  wire [12:0] val, // Q4.8 con signo de 12 bits
  input  wire [11:0] a,   // Q4.8 con signo de 12 bits
  output reg [7:0] y_out, // σ en unidades de 1/256
  output reg [3:0] val_sal_out // valor saliente (3 etapas)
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
    y_out <= 8'h00;
    val_sal_out <= 4'b0000;
  end else begin
    // Latencia de 3 etapas
    case (val[11:8])
      4'h0: begin
        y_out <= base[a];
        val_sal_out <= {base[a+1], base[a+2], base[a+3]};
      end
      4'h1: begin
        y_out <= base[a] + ((pendiente[a] * (val[7:0])) >> 8);
        val_sal_out <= {base[a+1] + ((pendiente[a+1] * (val[7:0])) >> 8),
                        base[a+2] + ((pendiente[a+2] * (val[7:0])) >> 8),
                        base[a+3] + ((pendiente[a+3] * (val[7:0])) >> 8)};
      end
      default: begin
        y_out <= 'bz;
        val_sal_out <= 'bz;
      end
    endcase

    // Limitador de salida
    if (!rst) begin
      if ((y_out + 128) > 255) begin
        y_out <= 255;
      end else begin
        y_out <= (y_out + 128) >> 8;
      end
    end
  end
end

// Salidas del módulo
assign y = y_out[7:0];
assign val_sal = val_sal_out;

endmodule
