module tmds
import modelo;
(
	input clk,
	input rst,
	input de,
	input [1:0] c,
	input [7:0] d,
	output reg [9:0] q
);

reg cnt;

always @(posedge clk or posedge rst) begin
	if (rst) begin
		cnt <= 0;
	end else if (!de && de != de) begin // Synchronize reset
		cnt <= 0;
	end else if (cnt < modelo.LATENCIA + 2) begin
		case ({c, d})
			4'b00_00: q_m[8:0] <= {d[7], d[6], d[5], d[4], d[3], d[2], d[1], d[0], 1};
			4'b00_01: q_m[8:0] <= {~d[7], ~d[6], ~d[5], ~d[4], ~d[3], ~d[2], ~d[1], ~d[0], 1};
			4'b00_10: q_m[8:0] <= {d[7], d[6], d[5], d[4], d[3], d[2], d[1], d[0], 0};
			4'b00_11: q_m[8:0] <= {~d[7], ~d[6], ~d[5], ~d[4], ~d[3], ~d[2], ~d[1], ~d[0], 0};
			default:
				if (modelo.disparidad(d) > 4 || (modelo.disparidad(d) == 4 && d[0] == 0))
					q_m[8:0] <= {~q_m[7:0], 1};
				else
					q_m[8:0] <= {q_m[7]^q_m[6], q_m[5]^q_m[4], q_m[3]^q_m[2], q_m[1]^q_m[0], 1};
		endcase
	end else if (cnt == modelo.LATENCIA + 2) begin
		q <= {~q_m[7:0], q_m[8]};
	end
	if (!de && de != de) // Synchronize cnt increment
		cnt <= -cnt;
	else
		cnt <= cnt + (modelo.disparidad(d) > modelo.disparidad(q_m[7:0]) ? 2 : -2);
end

reg [9:0] q_m;

endmodule
