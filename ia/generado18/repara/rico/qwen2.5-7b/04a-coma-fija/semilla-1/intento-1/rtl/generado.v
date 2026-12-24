module coma_fija #(
  parameter WA = 16,
  parameter FA = 15,
  parameter WB = 16,
  parameter FB = 15,
  parameter WO = 16,
  parameter FO = 15
) (
  input wire clk,
  input wire rst,
  input wire val_ent,
  input wire [WA-1:0] a,
  input wire [WB-1:0] b,
  input wire modo,
  input wire sat,
  output reg val_sal,
  output reg [WO-1:0] y,
  output reg desb
);
  reg [WA+WB-1:0] prod;
  reg [FO:0] y_int;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      val_sal <= 0;
      y <= 0;
      desb <= 0;
    end else if (val_ent) begin
      prod <= {a, a[WA-2:0]} * {b, b[WB-1:FB]};
      case (modo)
        0: y_int = prod[FO+1:FA+FB-FO];
        1: y_int = redondea(prod[FO+1:FA+FB-FO], FA+FB-FO, modo);
        2: y_int = convergente(prod[FO+1:FA+FB-FO], FA+FB-FO);
        3: y_int = lejos_de_cero(prod[FO+1:FA+FB-FO], FA+FB-FO);
      endcase
      y, desb <= ajusta(y_int, WO, sat);
      val_sal <= 1;
    end else begin
      val_sal <= 0;
    end
  end

  function automatic [FO:0] redondea(input [FO+1:0] p, input integer k, input integer modo);
    if (k == 0) return p;
    integer medio;
    reg [FO:0] desv;
    if (modo == 0) desv = 0;
    else if (modo == 1) desv = {FO{p[k+1]}};
    else if (modo == 2) desv = (p[k+1]) ? {FO{1}} : {FO{0}};
    else if (modo == 3) desv = (p[k+1]) ? -{FO{1}} : -{FO{0}};
    return p + desv;
  endfunction

  function automatic [FO:0] convergente(input [FO+1:0] p, input integer k);
    if (k == 0) return p;
    reg [FO:0] res;
    res = redondea(p, k-1, 2);
    if ((p[k]) && (res[k])) res += {FO{1}};
    else if ((!p[k]) && (!res[k])) res -= {FO{1}};
    return res;
  endfunction

  function automatic [FO:0] lejos_de_cero(input [FO+1:0] p, input integer k);
    if (k == 0) return p;
    reg [FO:0] res;
    res = redondea(p, k-1, 3);
    if ((p[k]) && (!res[k])) res -= {FO{1}};
    else if ((!p[k]) && (res[k])) res += {FO{1}};
    return res;
  endfunction

  function automatic [WO-1:0] ajusta(input [FO:0] s, input integer wo, input sat);
    reg [WO-1:0] lo, hi, y;
    if (wo == 0) begin
      if (!sat) y = s;
      else if (s < -1) y = -1;
      else y = 1;
    end else begin
      lo = -(1 << (wo - 1));
      hi = (1 << (wo - 1)) - 1;
      if (lo <= s && s <= hi) begin
        if (!sat) y = s[wo-1:0];
        else if (s < lo) y = lo;
        else y = hi;
      end else begin
        y = ((s - lo) % (1 << wo)) + lo;
      end
    end
    return y;
  endfunction
endmodule
