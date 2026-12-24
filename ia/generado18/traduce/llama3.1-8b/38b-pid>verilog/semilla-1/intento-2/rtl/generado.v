module pid(
  input  clk, rst, en, aw,
  input signed [W-1:0] cons, med,
  input signed [C-1:0] kp, ki, kd,
  output signed [W-1:0] u,
  output logic sat, val
);

parameter W = 16;
parameter C = 18;
parameter F = 12;
parameter FD = 2;
parameter UMAX = 1000;
parameter WA = 48;

reg signed [WA-1:0] acc;
reg signed [W+1:0] e, de, med_ant, prod, pt, dfil;
reg [4:0] fase;
logic sat_alto, sat_bajo, val_reg;
wire signed [W-1:0] u_wire; // Cambio en esta línea

initial begin
  $readmemh("pid.hex", mem);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    e <= 'd0;
    de <= 'd0;
    med_ant <= 'd0;
    prod <= 'd0;
    pt <= 'd0;
    acc <= 'd0;
    dfil <= 'd0;
    u_wire <= 'd0; // Cambio en esta línea
    fase <= 'd0;
    sat <= 1'b0;
    sat_alto <= 1'b0;
    sat_bajo <= 1'b0;
    val_reg <= 1'b0;
  end else begin
    if (en == 1'b1 && fase == 5'd0) begin
      e <= cons - med;
      de <= med_ant - med;
      med_ant <= med;
    end

    if (fase[2] == 1'b1) begin
      prod <= e * kp;
    end

    if (fase[1] == 1'b1) begin
      pt <= prod;
    end

    if (fase[2] == 1'b1) begin
      acc <= acc + prod;
    end

    if (fase[3] == 1'b1) begin
      dfil <= dfil + {FD{prod[W+1:WA]}} - dfil[WP-1:0];
    end

    if (fase[4] == 1'b1) begin
      if (pt > UMAX) begin
        u_wire <= UMAX;
        sat <= 1'b1;
        sat_alto <= 1'b1;
        sat_bajo <= 1'b0;
      end else if (pt < -UMAX) begin
        u_wire <= -UMAX;
        sat <= 1'b1;
        sat_alto <= 1'b0;
        sat_bajo <= 1'b1;
      end else begin
        u_wire <= pt[W-1:0];
        sat <= 1'b0;
        sat_alto <= 1'b0;
        sat_bajo <= 1'b0;
      end
    end

    fase <= {fase[3:0], (en && (fase != "00000"))};
    val_reg <= fase[4];
  end
end

assign u = u_wire;

always @(posedge clk) begin
  if (rst == 1'b1 || en == 1'b0) begin
    acc <= 'd0;
  end else begin
    case (fase)
      5'd0: acc <= acc + pt[W+1:WA];
      default: acc <= acc;
    endcase
  end
end

always @(posedge clk) begin
  if (rst == 1'b1 || en == 1'b0) begin
    dfil <= 'd0;
  end else begin
    case (fase)
      5'd3: dfil <= dfil + {FD{pt[W+1:WA]}} - dfil[WP-1:0];
      default: dfil <= dfil;
    endcase
  end
end

always @(posedge clk) begin
  if (rst == 1'b1 || en == 1'b0) begin
    u_wire <= 'd0;
  end else begin
    case (fase)
      5'd4: u_wire <= pt[W-1:0];
      default: u_wire <= u_wire;
    endcase
  end
end

always @(posedge clk) begin
  if (rst == 1'b1 || en == 1'b0) begin
    sat_alto <= 1'b0;
    sat_bajo <= 1'b0;
  end else begin
    case (fase)
      5'd4: begin
        if (pt > UMAX) begin
          sat_alto <= 1'b1;
          sat_bajo <= 1'b0;
        end else if (pt < -UMAX) begin
          sat_alto <= 1'b0;
          sat_bajo <= 1'b1;
        end else begin
          sat_alto <= 1'b0;
          sat_bajo <= 1'b0;
        end
      end
      default: sat_alto <= sat_alto;
    endcase

    case (fase)
      5'd4: begin
        if (pt > UMAX) begin
          sat_bajo <= 1'b0;
        end else if (pt < -UMAX) begin
          sat_alto <= 1'b0;
        end else begin
          sat_alto <= 1'b0;
          sat_bajo <= 1'b0;
        end
      end
      default: sat_bajo <= sat_bajo;
    endcase
  end
end

always @(posedge clk) begin
  if (rst == 1'b1 || en == 1'b0) begin
    val_reg <= 1'b0;
  end else begin
    case (fase)
      default: val_reg <= 1'b0;
    endcase
  end
end

assign sat = sat_alto | sat_bajo;

always @(posedge clk) begin
  if (rst == 1'b1 || en == 1'b0) begin
    u_wire <= 'd0;
  end else begin
    case (fase)
      default: u_wire <= u_wire;
    endcase
  end
end

assign val = val_reg;

endmodule
