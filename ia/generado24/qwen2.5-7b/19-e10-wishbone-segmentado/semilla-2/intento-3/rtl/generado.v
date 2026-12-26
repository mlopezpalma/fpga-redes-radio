module acelerador_seg (
  input wire clk,
  input wire rst,
  input wire [2:0] wb_adr_i,
  input wire wb_cyc_i,
  input wire wb_stb_i,
  input wire wb_we_i,
  input wire [31:0] wb_dat_i,
  output reg wb_ack_o,
  output reg wb_stall_o,
  output reg [31:0] wb_dat_o
);

  reg [31:0] acc, n, res;
  reg [31:0] a, b;
  reg [27:0] counter;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      acc <= 32'b0;
      n <= 5'b0;
      res <= 32'b0;
      a <= 32'b0;
      b <= 32'b0;
      wb_ack_o <= 1'b0;
      wb_stall_o <= 1'b0;
    end else begin
      reg addr;

      // Assign the value of wb_adr_i to addr
      addr = wb_adr_i;

      case (addr)
        2: if (wb_we_i) a <= wb_dat_i; // Write A
           else wb_dat_o <= a;         // Read A
        3: if (wb_we_i) n[27:0] <= wb_dat_i[27:0]; // Write N, lower 28 bits only
           else wb_dat_o <= n;         // Read N
        4: begin
            if (wb_we_i) b <= wb_dat_i; // Write B
            else begin
              counter <= 0;
              acc <= a * b;
            end
          end
        5: begin
            if (wb_we_i) ; // No action for write to ACC
            else res <= acc[n[4:0]]; // Read RES, n is 5 bits
          end
        6: wb_dat_o <= res; // Read RES
        default: ; // No action for other addresses
      endcase

      if (wb_cyc_i && wb_stb_i) begin
        wb_ack_o <= 1'b0;
        wb_stall_o <= 1'b1;
        case (addr)
          2, 3, 4: counter <= counter + 1; // Wait for next clock cycle after write
          default: ; // No action for other addresses
        endcase
      end else if (wb_cyc_i && wb_stb_i && (counter == 0)) begin
        wb_ack_o <= 1'b1;
        wb_stall_o <= 1'b0;
      end
    end
  end

endmodule
