module generador_lvds(
  input wire clk,
  input wire rst,
  input wire modo2r,
  input logic [11:0] i0, q0,
  input logic [11:0] i1, q1,
  output reg toma,
  output logic [5:0] d_r, d_f,
  output logic fr_r, fr_f
);

logic [23:0] muestra;
logic rx_frame;

always @(posedge clk or posedge rst) begin
  if (rst) begin
    toma <= 1'b0;
    d_r <= 6'b0;
    d_f <= 6'b0;
    fr_r <= 1'b0;
    fr_f <= 1'b0;
    rx_frame <= 1'b0;
  end else begin
    case (modo2r)
      1'b0: begin // 1R1T mode
        if (rx_frame) begin
          d_r[5] <= i0[11];
          d_r[4:0] <= {q0[11], q0[11:6]};
          d_f[5] <= i0[11];
          d_f[4:0] <= {q0[11], q0[11:6]};
        end else begin
          d_r <= 6'b0;
          d_f <= 6'b0;
        end
      end
      1'b1: begin // 2R2T mode
        if (rx_frame) begin
          d_r[5] <= i1[11];
          d_r[4:0] <= {q1[11], q1[11:6]};
          d_f[5] <= i1[11];
          d_f[4:0] <= {q1[11], q1[11:6]};
        end else begin
          d_r[5] <= i0[11];
          d_r[4:0] <= {q0[11], q0[11:6]};
          d_f[5] <= i0[11];
          d_f[4:0] <= {q0[11], q0[11:6]};
        end
      end
    endcase

    if (rx_frame) begin
      toma <= 1'b1;
    end else begin
      toma <= 1'b0;
    end

    rx_frame <= ~rx_frame;
  end
end

assign muestra = {i1[11:6], q1[11:6], i1[11], q1[11], i0[11:6], q0[11:6], i0[11], q0[11]};
always @(posedge clk) begin
  if (rx_frame) begin
    fr_r <= 1'b1;
    fr_f <= 1'b0;
  end else if (~rx_frame) begin
    fr_r <= 1'b0;
    fr_f <= 1'b1;
  end
end

endmodule
