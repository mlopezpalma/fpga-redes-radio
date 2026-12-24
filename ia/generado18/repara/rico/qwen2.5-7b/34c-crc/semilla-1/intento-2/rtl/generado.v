module crc_paralelo #(parameter W = 8,
                      parameter POLY = 9'h04C11DB7,
                      parameter INIT = 8'b0000_0000,
                      parameter XOROUT = 8'b0000_0000,
                      parameter REFLEJADO = 1,
                      parameter D = 8)
                     (input wire clk, reset,
                      input wire [7:0] data_in,
                      output reg [7:0] crc_out,
                      output reg residuo_ok);
   localparam LFSR_WIDTH = W;
   reg [LFSR_WIDTH-1:0] lfsr_reg;

   always @(posedge clk or posedge reset) begin
      if (reset) begin
         lfsr_reg <= INIT;
         crc_out <= 8'b0; // Inicializar el CRC
         residuo_ok <= 1'b0; // Residuo no inicializado
      end else begin
         for (integer i = 0; i < D; i = i + 1) begin
            bit [LFSR_WIDTH-1:0] new_lfsr;
            new_lfsr = {lfsr_reg[6:0], lfsr_reg[LFSR_WIDTH-1]};
            if (REFLEJADO)
               new_lfsr ^= POLY ^ data_in;
            else
               new_lfsr ^= POLY ^ {data_in, lfsr_reg[LFSR_WIDTH-2:1]};
            lfsr_reg <= new_lfsr;
         end
         crc_out <= lfsr_reg ^ XOROUT;
      end
   end

   always @(posedge clk) begin
      if (lfsr_reg == 8'hF4) // RESIDUO para CRC-32
         residuo_ok <= 1'b1;
      else
         residuo_ok <= 1'b0;
   end
endmodule
