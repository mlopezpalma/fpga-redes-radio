module puente_wb_axil
  (
   input logic clk,
   input logic rst,
   input logic wb_cyc_i,
   input logic wb_stb_i,
   input logic wb_we_i,
   input logic [5:0] wb_adr_i,
   input logic [3:0] wb_sel_i,
   input logic [31:0] wb_dat_i,
   output logic [31:0] wb_dat_o,
   output logic wb_ack_o,
   output logic wb_err_o,
   
   input logic m_aw_valid_i,
   output logic m_aw_ready_o,
   input logic [5:0] m_aw_addr_i,
   output logic m_aw_len_i,
   output logic m_aw_size_i,
   output logic m_aw_burst_i,
   output logic m_aw_lock_i,
   output logic m_aw_cache_i,
   output logic m_awprot_i,
   
   input logic m_w_valid_i,
   output logic m_w_ready_o,
   input logic [31:0] m_w_data_i,
   input logic [3:0] m_w_strb_i,
   
   output logic m_b_valid_o,
   input logic m_b_ready_i,
   output logic [1:0] m_b_resp_o,
   
   input logic m_ar_valid_i,
   output logic m_ar_ready_o,
   input logic [5:0] m_ar_addr_i,
   output logic m_ar_len_i,
   output logic m_ar_size_i,
   output logic m_ar_burst_i,
   output logic m_ar_lock_i,
   output logic m_ar_cache_i,
   output logic m_arprot_i,
   
   output logic m_r_valid_o,
   input logic m_r_ready_i,
   output logic [1:0] m_r_resp_o,
   output logic [31:0] m_r_data_o
  );
  
  // Internal signals
  logic aw_valid, ar_valid;
  logic w_valid;
  logic b_ready;
  logic r_ready;

  assign wb_dat_o = m_r_data_o;
  assign wb_ack_o = m_b_valid_o & m_b_ready_i;
  assign wb_err_o = (m_r_resp_o == 2'b10) | (m_b_resp_o == 2'b10);

  always_ff @(posedge clk or posedge rst)
    if (rst)
      aw_valid <= 0;
      ar_valid <= 0;
      w_valid <= 0;
    else
      begin
        if (wb_stb_i & wb_cyc_i)
          begin
            if (wb_we_i) // Write operation
              begin
                m_aw_ready_o <= 1;
                aw_valid <= 1;
                m_ar_ready_o <= 0;
                ar_valid <= 0;
                m_w_ready_o <= 1;
                w_valid <= 1;
                m_aw_addr_i <= wb_adr_i;
                m_aw_len_i <= 8'b0; // Length is not used in B4 classic
                m_aw_size_i <= 3'b2; // Burst size of 1 (single transfer)
                m_aw_burst_i <= 2'b00; // Fixed burst
                m_aw_lock_i <= 1'b0;
                m_aw_cache_i <= 4'b0000;
                m_awprot_i <= 3'b000;
                m_w_data_i <= wb_dat_i;
                m_w_strb_i <= wb_sel_i;
              end
            else // Read operation
              begin
                m_ar_ready_o <= 1;
                ar_valid <= 1;
                aw_valid <= 0;
                m_aw_ready_o <= 0;
                m_r_ready_i <= 1;
                r_ready <= 1;
                m_ar_addr_i <= wb_adr_i;
                m_ar_len_i <= 8'b0; // Length is not used in B4 classic
                m_ar_size_i <= 3'b2; // Burst size of 1 (single transfer)
                m_ar_burst_i <= 2'b00; // Fixed burst
                m_ar_lock_i <= 1'b0;
                m_ar_cache_i <= 4'b0000;
                m_arprot_i <= 3'b000;
              end
          end
        else if (aw_valid & aw_ready)
          begin
            aw_valid <= 0;
            ar_valid <= 0;
            w_valid <= 0;
          end
        else if (ar_valid & r_ready)
          begin
            ar_valid <= 0;
            b_ready <= 1;
          end
        else if (w_valid & m_w_ready_i)
          begin
            w_valid <= 0;
            b_ready <= 1;
          end
      end

  assign m_b_valid_o = b_ready;

endmodule

module pwm_wb
  (
   input logic clk,
   input logic rst,
   
   // Wishbone interface
   input logic wb_cyc_i,
   input logic wb_stb_i,
   input logic wb_we_i,
   input logic [5:0] wb_adr_i,
   input logic [3:0] wb_sel_i,
   input logic [31:0] wb_dat_i,
   output logic [31:0] wb_dat_o,
   output logic wb_ack_o,
   output logic wb_err_o,
   
   // AXI4-Lite interface
   input logic m_aw_valid_i,
   output logic m_aw_ready_o,
   input logic [5:0] m_aw_addr_i,
   output logic m_aw_len_i,
   output logic m_aw_size_i,
   output logic m_aw_burst_i,
   output logic m_aw_lock_i,
   output logic m_aw_cache_i,
   output logic m_awprot_i,
   
   input logic m_w_valid_i,
   output logic m_w_ready_o,
   input logic [31:0] m_w_data_i,
   input logic [3:0] m_w_strb_i,
   
   output logic m_b_valid_o,
   input logic m_b_ready_i,
   output logic [1:0] m_b_resp_o,
   
   input logic m_ar_valid_i,
   output logic m_ar_ready_o,
   input logic [5:0] m_ar_addr_i,
   output logic m_ar_len_i,
   output logic m_ar_size_i,
   output logic m_ar_burst_i,
   output logic m_ar_lock_i,
   output logic m_ar_cache_i,
   output logic m_arprot_i,
   
   output logic m_r_valid_o,
   input logic m_r_ready_i,
   output logic [1:0] m_r_resp_o,
   output logic [31:0] m_r_data_o
  );
  
  // Internal signals
  logic [20:0] pwm_reg;

  always_ff @(posedge clk or posedge rst)
    if (rst)
      pwm_reg <= 21'd0;
    else
      begin
        if (wb_stb_i & wb_cyc_i)
          begin
            case (wb_adr_i[5:3])
              3'b000: pwm_reg[20:8] <= wb_dat_i[12:4];
              3'b001: pwm_reg[7:0] <= wb_dat_i[3:0];
              3'b010: pwm_reg[20:16] <= wb_dat_i[15:11];
              3'b011: pwm_reg[15:8] <= wb_dat_i[12:4];
              3'b100: pwm_reg[7:0] <= wb_dat_i[3:0];
            endcase
          end
      end

  assign wb_dat_o = {pwm_reg, 16'h0};
  assign wb_ack_o = 1;
  assign wb_err_o = 0;

  always_ff @(posedge clk or posedge rst)
    if (rst)
      m_aw_ready_o <= 0;
      m_w_ready_o <= 0;
      m_b_valid_o <= 0;
      m_r_data_o <= 32'd0;
      m_r_resp_o <= 2'b00;
    else
      begin
        if (m_ar_valid_i)
          begin
            case (m_ar_addr_i[5:3])
              3'b000: m_r_data_o <= pwm_reg[20:8];
              3'b001: m_r_data_o <= pwm_reg[7:0];
              3'b010: m_r_data_o <= pwm_reg[20:16];
              3'b011: m_r_data_o <= pwm_reg[15:8];
              3'b100: m_r_data_o <= pwm_reg[7:0];
            endcase
            if (m_ar_valid_i & m_ar_ready_o)
              begin
                m_b_valid_o <= 1;
                m_r_resp_o <= 2'b00; // OK response
                m_b_ready_i <= 1;
                m_w_ready_o <= 0;
                m_aw_ready_o <= 0;
              end
          end
        else if (m_w_valid_i & m_w_ready_i)
          begin
            case (m_ar_addr_i[5:3])
              3'b000: pwm_reg[20:8] <= m_w_data_i[12:4];
              3'b001: pwm_reg[7:0] <= m_w_data_i[3:0];
              3'b010: pwm_reg[20:16] <= m_w_data_i[15:11];
              3'b011: pwm_reg[15:8] <= m_w_data_i[12:4];
              3'b100: pwm_reg[7:0] <= m_w_data_i[3:0];
            endcase
            m_b_valid_o <= 1;
            if (m_b_ready_i)
              begin
                m_b_valid_o <= 0;
                m_r_resp_o <= 2'b00; // OK response
                m_aw_ready_o <= 1;
                m_w_ready_o <= 0;
                m_ar_ready_o <= 1;
              end
          end
      end

endmodule
