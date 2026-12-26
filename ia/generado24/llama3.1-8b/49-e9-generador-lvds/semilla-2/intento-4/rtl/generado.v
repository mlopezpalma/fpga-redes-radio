module generador_lvds(
  input clk,
  input rst,
  input [1:0] modo2r,
  input signed [11:0] i0, q0, i1, q1,

  output reg toma,
  output reg [5:0] d_r, d_f,
  output reg fr_r, fr_f
);

reg [12:0] muestras;
reg [12:0] muestras_reg;

wire bus_salida;

reg [12:0] salida;

always_ff @(posedge clk) begin
  if (rst) begin
    muestras <= 'b0;
  end else begin
    muestras <= {i1[11:0], q1[11:0], i0[11:0], q0[11:0]};
  end
end

always_ff @(posedge clk) begin
  if (rst) begin
    toma <= 'b0;
  end else begin
    if (modo2r == 2'b01) begin // 1R1T
      toma <= ~toma;
      muestras_reg <= muestras;
    end else if (modo2r == 2'b10) begin // 2R2T
      toma <= ~toma;
      muestras_reg <= {i0[11:0], q0[11:0], i1[11:0], q1[11:0]};
    end
  end
end

always_ff @(posedge clk) begin
  if (rst) begin
    d_r <= 'b0;
    d_f <= 'b0;
  end else begin
    if (toma) begin
      case (modo2r)
        2'b01: begin // 1R1T
          d_r <= { muestras_reg[11], muestras_reg[10], muestras_reg[9], muestras_reg[8],
                  muestras_reg[7], muestras_reg[6], muestras_reg[5], muestras_reg[4],
                  muestras_reg[3], muestras_reg[2], muestras_reg[1], muestras_reg[0] };
          d_f <= { ~muestras_reg[11], ~muestras_reg[10], ~muestras_reg[9], ~muestras_reg[8],
                 ~muestras_reg[7], ~muestras_reg[6], ~muestras_reg[5], ~muestras_reg[4],
                 ~muestras_reg[3], ~muestras_reg[2], ~muestras_reg[1], ~muestras_reg[0] };
          fr_r <= muestras_reg[11];
          fr_f <= ~muestras_reg[11];
        end
        2'b10: begin // 2R2T
          d_r <= { muestras_reg[7], muestras_reg[6], muestras_reg[5], muestras_reg[4],
                  muestras_reg[3], muestras_reg[2], muestras_reg[1], muestras_reg[0] };
          d_f <= { ~muestras_reg[7], ~muestras_reg[6], ~muestras_reg[5], ~muestras_reg[4],
                 ~muestras_reg[3], ~muestras_reg[2], ~muestras_reg[1], ~muestras_reg[0] };
          fr_r <= muestras_reg[7];
          fr_f <= ~muestras_reg[7];
        end
      endcase
    end else begin
      d_r <= 'b0;
      d_f <= 'b0;
      fr_r <= 'b0;
      fr_f <= 'b0;
    end
  end
end

always_comb begin
  case (modo2r)
    2'b01: begin // 1R1T
      bus_salida = { muestras_reg[11], muestras_reg[10], muestras_reg[9], muestras_reg[8],
                     muestras_reg[7], muestras_reg[6], muestras_reg[5], muestras_reg[4],
                     muestras_reg[3], muestras_reg[2], muestras_reg[1], muestras_reg[0] };
    end
    2'b10: begin // 2R2T
      bus_salida = { muestras_reg[7], muestras_reg[6], muestras_reg[5], muestras_reg[4],
                     muestras_reg[3], muestras_reg[2], muestras_reg[1], muestras_reg[0] };
    end
  endcase
end

always_ff @(posedge clk) begin
  if (rst) begin
    salida <= 'b0;
  end else begin
    if (toma) begin
      //salida <= bus_salida;
    end
  end
end

assign d_r = muestras_reg[7:2];
assign d_f = muestras_reg[1:6];

assign fr_r = muestras_reg[11];
assign fr_f = ~muestras_reg[11];

always_ff @(posedge clk) begin
  if (rst) begin
    toma <= 'b0;
  end else begin
    toma <= ~toma;
  end
end

endmodule
