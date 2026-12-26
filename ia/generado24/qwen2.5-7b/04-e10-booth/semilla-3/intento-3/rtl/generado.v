module booth #(parameter W=16) (input clk, rst, inicio, a, b, output reg [W-1:0] p, output reg listo);
  parameter D = 3; // Number of bits from the multiplier to process per cycle

  wire [D+2:0] m;
  reg [W-1:0] accu;
  reg [W-1:0] shift_a;
  reg [W-2:0] shift_b;
  reg [W-1:0] mask;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      accu <= 0;
      shift_a <= a << 2;
      shift_b <= b >> 2;
      p <= 0;
      listo <= 0;
    end else if (inicio) begin
      accu <= 0;
      shift_a <= a << 2;
      shift_b <= b >> 2;
      mask <= 1 << (W-1);
    end else begin
      m <= {shift_b[W-2:0], 1'b0};
      case (m)
        4'd0: accu <= accu + 0;
        4'd1: accu <= accu - shift_a;
        4'd2: accu <= accu - shift_a << 1;
        4'd3: accu <= accu - shift_a << 2;
      endcase
      if (W/2) begin
        p <= accu;
        listo <= 1;
      end else begin
        shift_b <= {shift_b[W-3:0], 1'b0};
        shift_a <= {shift_a[W-3:0], a[0]};
        mask <= mask >> 1;
      end
    end
  end
endmodule
