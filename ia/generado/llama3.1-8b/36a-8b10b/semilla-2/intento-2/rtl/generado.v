module c8b10b (
  input clk,
  input rst,
  input [7:0] dato,
  input [2:0] k,
  output reg [9:0] cod,
  output reg rd
);

reg [4:0] x; // 5b/6b
reg [2:0] y; // 3b/4b

always @(posedge clk) begin
  if (rst) begin
    x <= 0;
    y <= 0;
  end else begin
    x <= dato[4:0];
    y <= dato[7:5];
  end
end

reg [6:0] abcdei; // 7 bits de la parte izquierda del símbolo
reg [3:0] fghj;   // 4 bits de la parte derecha del símbolo

always @(x or y) begin
  case ({y, x})
    5'b00000: abcdei <= T6[0];
    5'b00001: abcdei <= T6[1];
    5'b00010: abcdei <= T6[2];
    5'b00011: abcdei <= T6[3];
    5'b00100: abcdei <= T6[4];
    5'b00101: abcdei <= T6[5];
    5'b00110: abcdei <= T6[6];
    5'b00111: abcdei <= T6[7];
    5'b01000: abcdei <= T6[8];
    5'b01001: abcdei <= T6[9];
    5'b01010: abcdei <= T6[10];
    5'b01011: abcdei <= T6[11];
    5'b01100: abcdei <= T6[12];
    5'b01101: abcdei <= T6[13];
    5'b01110: abcdei <= T6[14];
    5'b01111: abcdei <= T6[15];
    5'b10000: abcdei <= T6[16];
    5'b10001: abcdei <= T6[17];
    5'b10010: abcdei <= T6[18];
    5'b10011: abcdei <= T6[19];
    5'b10100: abcdei <= T6[20];
    5'b10101: abcdei <= T6[21];
    5'b10110: abcdei <= T6[22];
    5'b10111: abcdei <= T6[23];
    5'b11000: abcdei <= T6[24];
    5'b11001: abcdei <= T6[25];
    5'b11010: abcdei <= T6[26];
    5'b11011: abcdei <= T6[27];
    5'b11100: abcdei <= T6[28];
    5'b11101: abcdei <= K28_6;
    default:   abcdei <= '0;
  endcase
end

always @(k or x) begin
  case ({x, k})
    8'b00000100: fghj <= T4_D[0];
    8'b00001000: fghj <= T4_D[1];
    8'b00010000: fghj <= T4_D[2];
    8'b00100000: fghj <= T4_D[3];
    8'b00110000: fghj <= T4_D[4];
    8'b01000000: fghj <= T4_D[5];
    8'b01100000: fghj <= T4_D[6];
    8'b10000000: fghj <= T4_D[7];
    default:     fghj <= '0;
  endcase
end

reg desequio; // 1 si la parte izquierda del símbolo está desequilibrada
reg rd6;      // RD tras el símbolo

always @(abcdei or fghj) begin
  if (unos(abcdei) != 3) begin
    desequio <= 1;
  end else begin
    desequio <= '0;
  end

  if ((desequio || (x == 7))) begin
    rd6 <= 1;
  end else begin
    rd6 <= '0;
  end
end

reg [9:0] cod_val; // valor del símbolo de 10 bits
reg abcdei_val; // parte izquierda del símbolo
reg fghj_val;   // parte derecha del símbolo
reg rd_val;     // RD tras el símbolo

always @(posedge clk) begin
  if (rst) begin
    cod_val <= '0;
    abcdei_val <= '0;
    fghj_val <= '0;
    rd_val <= '0;
  end else begin
    case ({y, x})
      5'b00000: begin
        abcdei_val <= T6[0];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b00001: begin
        abcdei_val <= T6[1];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b00010: begin
        abcdei_val <= T6[2];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b00011: begin
        abcdei_val <= T6[3];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b00100: begin
        abcdei_val <= T6[4];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b00101: begin
        abcdei_val <= T6[5];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b00110: begin
        abcdei_val <= T6[6];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b00111: begin
        abcdei_val <= T6[7];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01000: begin
        abcdei_val <= T6[8];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01001: begin
        abcdei_val <= T6[9];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01010: begin
        abcdei_val <= T6[10];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01011: begin
        abcdei_val <= T6[11];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01100: begin
        abcdei_val <= T6[12];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01101: begin
        abcdei_val <= T6[13];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01110: begin
        abcdei_val <= T6[14];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b01111: begin
        abcdei_val <= T6[15];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10000: begin
        abcdei_val <= T6[16];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10001: begin
        abcdei_val <= T6[17];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10010: begin
        abcdei_val <= T6[18];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10011: begin
        abcdei_val <= T6[19];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10100: begin
        abcdei_val <= T6[20];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10101: begin
        abcdei_val <= T6[21];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10110: begin
        abcdei_val <= T6[22];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b10111: begin
        abcdei_val <= T6[23];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b11000: begin
        abcdei_val <= T6[24];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b11001: begin
        abcdei_val <= T6[25];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b11010: begin
        abcdei_val <= T6[26];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b11011: begin
        abcdei_val <= T6[27];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b11100: begin
        abcdei_val <= T6[28];
        if (rd6) abcdei_val ^= 'F';
      end
      5'b11101: begin
        abcdei_val <= K28_6;
        if (rd6) abcdei_val ^= 'F';
      end
      default:   abcdei_val <= '0;
    endcase

    case ({x, k})
      8'b00000100: fghj_val <= T4_D[0];
      8'b00001000: fghj_val <= T4_D[1];
      8'b00010000: fghj_val <= T4_D[2];
      8'b00100000: fghj_val <= T4_D[3];
      8'b00110000: fghj_val <= T4_D[4];
      8'b01000000: fghj_val <= T4_D[5];
      8'b01100000: fghj_val <= T4_D[6];
      8'b10000000: fghj_val <= T4_D[7];
      default:     fghj_val <= '0;
    endcase

    if (rd6) begin
      abcdei_val ^= 'F';
      case ({y, x})
        5'b00000: abcdei_val ^= 'F';
        5'b00111: abcdei_val ^= 'F';
        default:   abcdei_val = abcdei;
      endcase
    end

    if (k && x == 28) begin
      cod_val <= {abcdei_val, fghj_val};
    end else begin
      case ({y, x})
        5'b00000: cod_val <= {abcdei_val, fghj_val};
        default:   cod_val = '0;
      endcase
    end

    rd_val <= (desequio || (x == 7));
  end
end

assign cod = {cod_val[9], abcdei_val, fghj_val};
assign rd = rd_val;

endmodule
