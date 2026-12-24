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
      // Calcular el producto completo
      prod <= {a, a[WA-2:0]} * {b, b[WB-2:0]};
      
      // Redondeo según el modo especificado
      case (modo)
        0: y_int = prod[FO+1:FA+FB-FO];
        1: begin
            int desv;
            if (prod[FA+FB-FO]) desv = 1; else desv = 0;
            y_int = prod[FO+1:FA+FB-FO] + ({FO{desv}} >> 1);
          end
        2: begin
            int desv;
            if (prod[FA+FB-FO]) desv = 1; else desv = 0;
            y_int = (prod[FO+1:FA+FB-FO] + ({FO{desv}})) >>> 1;
          end
        3: begin
            int desv;
            if (!prod[FA+FB-FO]) desv = 1; else desv = 0;
            y_int = prod[FO+1:FA+FB-FO] - ({FO{~desv}} >> 1);
          end
      endcase
      
      // Ajustar el resultado según la saturación
      if (sat) begin
        int lo, hi;
        lo = -(1 << (WO - 1));
        hi = (1 << (WO - 1)) - 1;
        if (y_int > hi || y_int < lo) begin
          desb <= 1;
          if (y_int > hi)
            y <= hi;
          else
            y <= lo;
        end else begin
          desb <= 0;
          y <= y_int[WO-1:0];
        end
      end else begin
        desb <= 0;
        y <= y_int[WO-1:0];
      end
      
      val_sal <= 1;
    end else begin
      val_sal <= 0;
    end
  end
endmodule
