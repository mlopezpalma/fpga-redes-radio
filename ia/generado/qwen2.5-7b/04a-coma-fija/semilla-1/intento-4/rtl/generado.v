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
  reg [FO+1:0] y_int;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      val_sal <= 0;
      y <= 0;
      desb <= 0;
    end else if (val_ent) begin
      prod <= {a, a[WA-2:0]} * {b, b[WB-2:0]};
      
      case (modo)
        0: 
          y_int = prod[FO+1:FA+FB-FO];
        1: 
          y_int = prod[FO+1:FA+FB-FO] + ({FO{prod[FA+FB-FO]} >> 1});
        2: 
          y_int = (prod[FO+1:FA+FB-FO] + {FO{prod[FA+FB-FO]}}) >>> 1;
        3: 
          y_int = prod[FO+1:FA+FB-FO] - ({FO{~(prod[FA+FB-FO]) >> 1}});
      endcase
      
      y <= y_int[WO-1:0];
      desb <= (y_int > WO) || (y_int < -(1 << (WO-1)));
      val_sal <= 1;
    end else begin
      val_sal <= 0;
    end
  end
endmodule
