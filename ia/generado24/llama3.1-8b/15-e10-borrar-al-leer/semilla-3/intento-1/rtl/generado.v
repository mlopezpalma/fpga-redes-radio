module histograma(
  input   clk,
  input   rst,
  input   val,
  input   dato [B-1:0],
  input   lee,
  input   dir [B-1:0],
  output  cuenta [W-1:0],
  output  val_cuenta,
  output  listo
);

reg [W-1:0]    cuenta;
reg            val_cuenta, listo;

always @(posedge clk) begin
  if (rst) begin
    cuenta <= 0;
    val_cuenta <= 0;
    listo <= 0;
  end else begin
    // lectura destructiva
    case ({val, lee})
      2'b00: begin
        cuenta <= dato + 1;
        val_cuenta <= 0;
        listo <= 0;
      end
      2'b01: begin
        if (cuenta != dato) begin
          cuenta <= dato;
          val_cuenta <= 1;
          listo <= 0;
        end else begin
          cuenta <= 0;
          val_cuenta <= 0;
          listo <= 1;
        end
      end
      default: begin
        val_cuenta <= 0;
        listo <= 0;
      end
    endcase
  end
end

endmodule // histograma
