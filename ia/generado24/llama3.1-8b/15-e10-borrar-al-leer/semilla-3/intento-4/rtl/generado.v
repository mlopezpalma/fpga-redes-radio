module histograma(
  input   clk,
  input   rst,
  input   val,
  input   dato [B-1:0],
  input   lee,
  input   dir [B-1:0],
  output reg [W-1:0]    cuenta,
  output reg            val_cuenta,
  output reg            listo
);

reg [B-1:0]     ptr;
reg             borrando, q;

always @(posedge clk) begin
  if (rst) begin
    cuenta <= 0;
    val_cuenta <= 0;
    listo <= 0;
    borrading <= 0;
    ptr <= 0;
    q <= 0;
  end else begin
    // lectura destructiva
    case ({val, lee})
      2'b00: begin
        if (borrading == 1) begin
          ptr <= (ptr + 1) % ((1 << B) - 1);
          if (ptr == (1 << B) - 1) begin
            borrading <= 0;
            listo <= 1;
          end else begin
            borrading <= 1;
          end
        end else begin
          cuenta <= dato + 1;
          val_cuenta <= 0;
          listo <= 0;
        end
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
        if (borrading == 1) begin
          ptr <= (ptr + 1) % ((1 << B) - 1);
          if (ptr == (1 << B) - 1) begin
            borrading <= 0;
            listo <= 1;
          end else begin
            borrading <= 1;
          end
        end else begin
          val_cuenta <= 0;
          listo <= 0;
        end
      end
    endcase
  end
end

always @(posedge clk) begin
  if (rst) begin
    q <= 0;
  end else begin
    if (val == 1 && lee == 0) begin
      q <= dato;
    end else begin
      q <= 0;
    end
  end
end

always @(posedge clk) begin
  if (rst) begin
    borrading <= 0;
  end else begin
    if (val == 1 && lee == 0) begin
      borrading <= 1;
    end else begin
      borrading <= 0;
    end
  end
end

always @(posedge clk) begin
  if (rst) begin
    ptr <= 0;
  end else begin
    if (val == 1 && lee == 0) begin
      ptr <= dato;
    end else begin
      ptr <= 0;
    end
  end
end

assign cuenta = ptr;

endmodule // histograma
