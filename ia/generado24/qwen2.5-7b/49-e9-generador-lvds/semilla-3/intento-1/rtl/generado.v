module generador_lvds (
  input wire clk,
  input wire rst,
  input wire modo2r,
  input wire [11:0] i0,
  input wire [11:0] q0,
  input wire [11:0] i1,
  input wire [11:0] q1,
  output reg toma,
  output reg [5:0] d_r,
  output reg [5:0] d_f,
  output reg fr_r,
  output reg fr_f
);

  // Estados del finite state machine (FSM)
  typedef enum logic [2:0] {
    EST_INIT = 3'b000,
    EST_R1T = 3'b001,
    EST_R2T = 3'b010,
    EST_F1R = 3'b011,
    EST_F2R = 3'b100,
    EST_F1F = 3'b101,
    EST_F2F = 3'b110
  } state_t;

  state_t state, next_state;
  logic [5:0] i_r, q_r, i_f, q_f;
  logic rx_frame;

  // Registros para los flancos de subida y bajada
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      d_r <= 6'b000000;
      d_f <= 6'b000000;
      fr_r <= 1'b0;
      fr_f <= 1'b0;
    end else begin
      d_r <= i_r;
      d_f <= i_f;
      fr_r <= rx_frame;
      fr_f <= ~rx_frame;
    end
  end

  // FSM para la generación de los datos
  always_ff @(posedge clk or posedge rst) begin
    if (rst) state <= EST_INIT;
    else state <= next_state;
  end

  always_comb begin
    next_state = state;
    toma = 1'b0;
    case (state)
      EST_INIT: begin
        if (!rst) begin
          i_r = i0[5:0];
          q_r = q0[5:0];
          i_f = i0[11:6];
          q_f = q0[11:6];
          next_state = (modo2r ? EST_R2T : EST_R1T);
        end
      end
      EST_R1T: begin
        i_r = i1[5:0];
        q_r = q1[5:0];
        i_f = i1[11:6];
        q_f = q1[11:6];
        next_state = (modo2r ? EST_F2R : EST_F1F);
        toma = 1'b1;
      end
      EST_R2T: begin
        i_r = i1[5:0];
        q_r = q1[5:0];
        i_f = i1[11:6];
        q_f = q1[11:6];
        next_state = (modo2r ? EST_F1R : EST_F2F);
        toma = 1'b1;
      end
      EST_F1R: begin
        rx_frame = 1'b1;
        i_r = i0[5:0];
        q_r = q0[5:0];
        next_state = (modo2r ? EST_R2T : EST_R1T);
      end
      EST_F2R: begin
        rx_frame = 1'b1;
        i_r = i0[5:0];
        q_r = q0[5:0];
        next_state = (modo2r ? EST_R1T : EST_R2T);
      end
      EST_F1F: begin
        rx_frame = 1'b0;
        i_r = i0[5:0];
        q_r = q0[5:0];
        next_state = (modo2r ? EST_R2T : EST_R1T);
      end
      EST_F2F: begin
        rx_frame = 1'b0;
        i_r = i0[5:0];
        q_r = q0[5:0];
        next_state = (modo2r ? EST_R1T : EST_R2T);
      end
    endcase
  end

endmodule
