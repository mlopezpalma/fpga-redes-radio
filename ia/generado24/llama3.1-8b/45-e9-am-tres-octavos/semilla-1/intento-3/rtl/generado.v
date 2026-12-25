module am_tres_octavos #(parameter W=16, K=10, F=8) (
  input wire clk,
  input wire rst,
  input signed [W-1:0] i_ent,
  input signed [W-1:0] q_ent,
  output reg signed [W+1:0] val_sal,
  output reg signed [W+1:0] env_sal,
  output reg signed [W+3:0] audio
);

reg signed [F-1:0] e1, v;
reg signed [W-1:0] i_almacenado;

always @(posedge clk)
begin
  if (rst)
    begin
      val_sal <= 0;
      env_sal <= 0;
      audio <= 0;
      e1 <= 0;
      v <= 0;
      i_almacenado <= 0;
    end
  else
    begin
      i_almacenado <= i_ent;
      val_sal <= val_sal - (val_sal >> K) + ((envolvente(i_almacenado, q_ent) - e1) << F);
      env_sal <= envolvente(i_almacenado, q_ent);
      audio <= (val_sal + (1 << (F-1))) >> F;
      e1 <= envolvente(i_almacenado, q_ent);
    end
end

function signed [W+1:0] envolvente(input signed [W-1:0] i, input signed [W-1:0] q);
  localparam W = $bits(i);
  localparam K = 10;
  localparam F = 8;

  reg signed [W-1:0] ai, aq, mx, mn;

  begin
    // Calcular valor absoluto manualmente
    ai = (i >= 0) ? i : -i;
    aq = (q >= 0) ? q : -q;

    mx = (ai > aq) ? ai : aq;
    mn = (ai < aq) ? ai : aq;

    envolvente = mx + ((3 * mn) >> 3);
  end
endfunction

endmodule
