module producto_q (
  input clk,
  input rst,
  input signed [W-1:0] a,
  input signed [W-1:0] b,
  output signed [W-1:0] y);

parameter W = 16;   // bits de a, b e y (con signo)
parameter F = 15;   // bits fraccionarios

reg signed [2*(W + F) - 1:-F] p;

function signed [2*(W + F) - 1:-F] to_sfixed(signed [W-1:0] a, int unsigned high, int low);
  reg [high:low] result;
  for (int i = 0; i <= W-1; i++) begin
    if (a[i]) begin
      result[high-i] = 1'b1;
      break;
    end
  end
  return {result, {2*(W + F) - high - 1:{1'b0}}};
endfunction

function signed [2*(W + F) - 1:-F] resize(signed [2*(W + F) - 1:-F] a, int unsigned high, int low,
                                    string mode = "round", string round_mode = "convergent");
  case (mode)
    "saturate": begin
      if (a[-low-1]) begin
        return {2*(W + F){{1'b0}}};
      end else begin
        return a;
      end
    end
    default: begin
      if (mode == "round") begin
        case (round_mode)
          "convergent": begin
            reg [high:low] result;
            for (int i = 0; i <= W-1; i++) begin
              if (a[i]) begin
                result[high-i] = 1'b1;
                break;
              end
            end
            return {result, {2*(W + F) - high - 1:{1'b0}}};
          end
          default: begin
            $error("round_mode should be 'convergent' or 'truncation'");
          end
        endcase
      end else begin
        $error("mode should be 'saturate', 'round' or 'truncate'");
      end
    end
  endcase
endfunction

always @(posedge clk) begin
    if (rst == 1) begin
        p <= {2*(W + F) - 1:{1'b0}};
        y <= {W{1'b0}};
    end else begin
        // etapa 1: producto exacto (un DSP)
        p <= to_sfixed(a, W + F + 1, -F) * to_sfixed(b, W + F + 1, -F);
        // etapa 2: vuelta al formato de salida
        y <= signed(resize(p, W + F + 1, -F));
    end
end

endmodule
