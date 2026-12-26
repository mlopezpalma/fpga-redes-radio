module acelerador_seg (
  input wire clk,
  input wire rst,
  input wire [2:0] wb_adr_i,
  input wire wb_cyc_i, wb_stb_i, wb_we_i,
  input wire [31:0] wb_dat_i,
  output reg wb_ack_o,
  output reg wb_stall_o,
  output reg [31:0] wb_dat_o,
  input wire [2:0] wb_sel_i
);
  reg [31:0] acc, n, res;
  reg [7:0] despl;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      acc <= 0;
      n <= 0;
      res <= 0;
      despl <= 0;
      wb_ack_o <= 0;
      wb_stall_o <= 0;
    end else if (wb_cyc_i & wb_stb_i & ~wb_stall_o) begin
      case (wb_adr_i)
        2: acc <= wb_dat_i; // A
        3: n <= wb_dat_i;   // B
        4: res <= acc + n;  // ACC
        5: despl <= wb_dat_i; // N
        6: begin
            if (despl == 0) begin
              wb_ack_o <= 1;
              case (wb_adr_i)
                4: wb_dat_o <= res;
                5: wb_dat_o <= n;
                7: wb_dat_o <= acc + n;
              endcase
            end else despl <= despl - 1;
          end
        7: begin
            if (despl == 0) begin
              wb_ack_o <= 1;
              case (wb_adr_i)
                4: wb_dat_o <= res;
                5: wb_dat_o <= n;
                7: wb_dat_o <= acc + n;
              endcase
            end else despl <= despl - 1;
          end
        default: begin
          wb_ack_o <= 0;
          wb_stall_o <= 1;
        end
      endcase

      // Ensure wb_sel_i is within the valid range (0-7)
      case (wb_adr_i)
        2, 3, 4, 5, 6: wb_sel_i = 8'b0000_0001; // Select A
        7: wb_sel_i = 8'b0000_0010;            // Select ACC or RES
        default: wb_sel_i = 8'b0000_0000;      // Default to no selection
      endcase
    end
  end

endmodule
