module pid (
  input  clk,
  input  rst,
  input  en,
  input  aw,
  input signed [W-1:0] cons,
  input signed [C-1:0] kp, ki, kd,
  output signed [W-1:0] u,
  output logic sat,
  output logic val
);

parameter W = 16;
parameter C = 18;
parameter F = 12;
parameter FD = 2;
parameter UMAX = 1000;
parameter WA = 48;

reg signed [WA-1:0] acc;
reg signed [WP-1:0] prod, pt, dfil;
reg signed [W+1:0] e, de;
reg signed [W-1:0] med_ant;
reg logic sat_alto, sat_bajo;
wire logic val; // Cambie esto a un wire
logic fase;

initial begin
  $readmemh("pid.hex", mem);
end

always @(posedge clk) begin
  if (rst == 1'b1) begin
    e <= {W{1'b0}};
    de <= {W+1{1'b0}};
    med_ant <= {W-1{1'b0}};
    prod <= {WP{1'b0}};
    pt <= {WP{1'b0}};
    acc <= {WA{1'b0}};
    dfil <= {WP+1{1'b0}};
    u <= {W{1'b0}};
    sat <= 1'b0;
    sat_alto <= 1'b0;
    sat_bajo <= 1'b0;
    val <= 1'b0; // Cambie esto a un asignación
  end else begin
    // Ciclo 0
    if (en == 1'b1 && fase == 5'b00000) begin
      e <= cons - med;
      de <= med_ant - med;
      med_ant <= med;
    end

    // Ciclos 1 a 3
    case(fase[2:0])
      3'b001: prod <= e * kp;
      3'b010: prod <= e * ki;
      3'b011: prod <= e * kd;
      default: prod <= {WP{1'b0}};
    endcase

    // Ciclo 4
    if (fase[2] == 1'b1) begin
      acc <= acc + prod;
    end

    // Ciclo 5
    if (fase[3] == 1'b1) begin
      dfil <= dfil + {WP+1{prod[W-1]}};
    end

    // Ciclo 6
    if (fase[4] == 1'b1) begin
      logic vr; // Declaración de la variable
      if (vr > UMAX) begin
        u <= UMAX;
        sat <= 1'b1;
        sat_alto <= 1'b1;
        sat_bajo <= 1'b0;
      elsif (vr < -UMAX) begin
        u <= -UMAX;
        sat <= 1'b1;
        sat_alto <= 1'b0;
        sat_bajo <= 1'b1;
      else
        u <= vr[W-1:0];
        sat <= 1'b0;
        sat_alto <= 1'b0;
        sat_bajo <= 1'b0;
      end
    end

    // Actualizar fase
    if (en == 1'b1) begin
      fase <= {fase[3:0], en};
    end
  end
end

// Variables intermedias
assign vr = acc + pt + dfil;

// Constantes
parameter WP = W + 1 + C;
parameter L = {{WA{1'b0}}, UMAX} << F;

endmodule
