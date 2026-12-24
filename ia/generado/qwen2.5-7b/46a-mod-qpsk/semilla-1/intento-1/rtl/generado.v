module mod_qpsk #(
  parameter L = 4
)(input clk, input rst_n,
  output reg pide,
  input d,
  output wire i, q,
  input [21:0] fir_i_val, input [21:0] fir_q_val);
  
  localparam N = 25;
  localparam WX = 2;
  localparam WC = 18;
  localparam FRAC = 4;
  localparam WA = 21;
  localparam WO = 16;
  localparam SIMETRICO = 1;

  reg [3:0] state;
  reg [1:0] symbol;
  
  typedef enum {IDLE, READ_SYMBOL} state_t;
  
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= IDLE;
      pide <= 0;
      symbol <= 0;
    end else begin
      case (state)
        IDLE: begin
          if (d) begin
            symbol <= d[1:0];
            state <= READ_SYMBOL;
            pide <= 1;
          end
        end
        READ_SYMBOL: begin
          if (~pide) begin
            pide <= 0;
            if (state == IDLE && symbol != 0) begin
              for (int i = 1; i < L-1; i++) begin
                symbol <= 0;
              end
            end else if (symbol != 0) begin
              case (symbol)
                2'b01: begin
                  pide <= 1;
                  symbol <= 0;
                end
                2'b10: begin
                  pide <= 1;
                  symbol <= 1;
                end
              endcase
            end else if (state == IDLE) begin
              state <= IDLE;
            end
          end
        end
      endcase
    end
  end

  wire i_val, q_val;
  fir_ts #(
    .N(N),
    .WX(WX),
    .WC(WC),
    .FRAC(FRAC),
    .WA(WA),
    .WO(WO),
    .SIMETRICO(SIMETRICO)
  ) fir_i (
    .clk(clk), .rst_n(rst_n), .pide(pide), .d(symbol[0]), .val(i_val), .out(i)
  );
  
  fir_ts #(
    .N(N),
    .WX(WX),
    .WC(WC),
    .FRAC(FRAC),
    .WA(WA),
    .WO(WO),
    .SIMETRICO(SIMETRICO)
  ) fir_q (
    .clk(clk), .rst_n(rst_n), .pide(pide), .d(symbol[1]), .val(q_val), .out(q)
  );
  
endmodule
