module estereo_sad #(parameter ANCHO=160, parameter BPP=8, parameter D=16) (
  input clk,
  input rst,
  input val_e,
  input sof_e,
  input [ANCHO*BPP-1:0] izq_e,
  input [ANCHO*BPP-1:0] der_e,
  output reg dentro_s,
  output reg [D-1:0] disp_s,
  output reg [31:0] sad_s,
  output reg sof_s
);
  // Window selector and SAD calculation
  wire [2*ANCHO*BPP-1:0] izq_win, der_win;
  wire [D-1:0] disp_min;
  wire [31:0] sad_min;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      dentro_s <= 1'b0;
      disp_s <= 0;
      sad_s <= 0;
      sof_s <= 1'b0;
    end else if (val_e && !sof_e) begin
      // Select window from izq and der
      for (integer d = 0; d < D; d = d + 1) begin
        assign izq_win = izq_e[(d+2)*ANCHO*BPP - 1 : d*ANCHO*BPP];
        assign der_win = der_e[3*ANCHO*BPP - (d+2)*ANCHO*BPP - 1 : 3*ANCHO*BPP - (d+1)*ANCHO*BPP];

        // Calculate SAD
        wire [31:0] sad_d = $signed({der_win[2*ANCHO*BPP-1:ANCHO*BPP], {ANCHO*BPP{1'b0}}} - {izq_win[2*ANCHO*BPP-1:ANCHO*BPP], {ANCHO*BPP{1'b0}}});
        if (d == 0) begin
          sad_min <= sad_d;
          disp_min <= d;
        end else begin
          if (sad_d < sad_min) begin
            sad_min <= sad_d;
            disp_min <= d;
          end
        end

        // Check within image bounds
        wire [ANCHO-1:0] x = d + 2;
        wire dentro = (x >= D+1);
        if (d == D-1 && dentro) begin
          dentro_s <= 1'b1;
          disp_s <= disp_min;
          sad_s <= sad_min;
          sof_s <= sof_e;
        end
      end
    end else if (!val_e) begin
      dentro_s <= 1'b0;
      disp_s <= 0;
      sad_s <= 0;
      sof_s <= 1'b0;
    end
  end
endmodule
