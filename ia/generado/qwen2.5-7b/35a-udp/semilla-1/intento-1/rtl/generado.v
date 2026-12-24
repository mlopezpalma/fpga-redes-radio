module udp_tx #(parameter LONG=64) (
	input wire clk,
	input wire rst,
	output reg tx_en,
	output reg [7:0] txd,
	input wire escribe,
	input wire envia,
	input wire [15:0] dir,
	input wire [7:0] dato
);

reg [23:0] ident;
reg [31:0] sum_ip;
reg [31:0] fcs;
reg [31:0] crc_reg;
reg [31:0] crc_poly = 32'hEDB88320;

// MAC addresses
localparam byte_t mac_src = 8'h02_00_00_00_00_30;
localparam byte_t mac_dst = 8'hFF_FF_FF_FF_FF_FF;

// IP addresses and other constants
localparam byte_t ip_src = 4'hc0_a8_0a_1e;
localparam byte_t ip_dst = 4'hc0_a8_0a_01;
localparam int_t ttl = 64;
localparam byte_t port_src = 16'd30000;
localparam byte_t port_dst = 16'd30001;

// Predefined preamble and header
localparam byte_t preamble = 7'h55_55_55_55_55_dd;
localparam int_t header_size = 42; // Ethernet II, IPv4 (no options), UDP

// State machine states
typedef enum bit [3:0] {
	IDLE,
	WRITE_MAC_DST,
	WRITE_MAC_SRC,
	WRITE_IP_SRC,
	WRITE_IP_DST,
	WRITE_TTL,
	WRITE_PORT_SRC,
	WRITE_PORT_DST,
	WRITE_HEADER,
	WRITE_PAYLOAD,
	CALC_FCS,
	SEND_TRAILERS
} state_t;

state_t state = IDLE;
reg [7:0] txd_data [15:0];
reg [31:0] fcs_reg = 32'hDEBB_20E3; // Initial FCS value

always @(posedge clk or posedge rst) begin
	if (rst) begin
		state <= IDLE;
		txd_data <= {8{7'b0}};
		fcs_reg <= 32'hDEBB_20E3;
	end else begin
		case(state)
			IDLE: begin
				if (envia) begin
					state <= WRITE_MAC_DST;
					txd_data[0] = preamble[7];
					txd_data[1] = preamble[6];
					txd_data[2] = preamble[5];
					txd_data[3] = preamble[4];
					txd_data[4] = preamble[3];
					txd_data[5] = preamble[2];
					txd_data[6] = preamble[1];
					txd_data[7] = preamble[0];
				end
			end
			WRITE_MAC_DST: begin
				if (escribe) begin
					txd_data[dir] = mac_dst;
					if (dir == 5) begin
						state <= WRITE_MAC_SRC;
					end else if (dir < 6) begin
						state <= IDLE;
					end
				end
			end
			WRITE_MAC_SRC: begin
				if (escribe) begin
					txd_data[dir] = mac_src;
					if (dir == 5) begin
						state <= WRITE_IP_SRC;
					end else if (dir < 6) begin
						state <= IDLE;
					end
				end
			end
			WRITE_IP_SRC: begin
				if (escribe) begin
					txd_data[dir] = ip_src >> ((5 - dir) * 8);
					if (dir == 3) begin
						state <= WRITE_IP_DST;
					end else if (dir < 4) begin
						state <= IDLE;
					end
				end
			end
			WRITE_IP_DST: begin
				if (escribe) begin
					txd_data[dir] = ip_dst >> ((5 - dir) * 8);
					if (dir == 3) begin
						state <= WRITE_TTL;
					end else if (dir < 4) begin
						state <= IDLE;
					end
				end
			end
			WRITE_TTL: begin
				if (escribe) begin
					txd_data[dir] = ttl >> ((5 - dir) * 8);
					if (dir == 3) begin
						state <= WRITE_PORT_SRC;
					end else if (dir < 4) begin
						state <= IDLE;
					end
				end
			end
			WRITE_PORT_SRC: begin
				if (escribe) begin
					txd_data[dir] = port_src >> ((5 - dir) * 8);
					if (dir == 3) begin
						state <= WRITE_HEADER;
					end else if (dir < 4) begin
						state <= IDLE;
					end
				end
			end
			WRITE_PORT_DST: begin
				if (escribe) begin
					txd_data[dir] = port_dst >> ((5 - dir) * 8);
					if (dir == 3) begin
						state <= WRITE_HEADER;
					end else if (dir < 4) begin
						state <= IDLE;
					end
				end
			end
			WRITE_HEADER: begin
				if (escribe) begin
					txd_data[dir] = {16{8'h0}}; // Placeholder for header bytes
					if (dir == 23) begin
						state <= WRITE_PAYLOAD;
					end else if (dir < 24) begin
						state <= IDLE;
					end
				end
			end
			WRITE_PAYLOAD: begin
				if (escribe) begin
					txd_data[dir] = dato;
					if (dir == LONG - 1) begin
						state <= CALC_FCS;
					end else if (dir < LONG) begin
						state <= IDLE;
					end
				end
			end
			CALC_FCS: begin
				fcs_reg = crc32(txd_data);
				state <= SEND_TRAILERS;
			end
			SEND_TRAILERS: begin
				txd_data[0] = 8'hdd;
				txd_data[1] = 8'h55;
				txd_data[2] = 8'h55;
				txd_data[3] = 8'h55;
				txd_data[4] = 8'h55;
				txd_data[5] = 8'hdd;
				if (dir == 6) begin
					state <= IDLE;
				end else if (dir < 7) begin
					state <= IDLE;
				end
			end
		endcase
	end
end

always @(posedge clk or posedge rst) begin
	if (rst) begin
		fcs_reg <= 32'hDEBB_20E3;
	end else if (state == CALC_FCS) begin
		fcs_reg = crc32(txd_data);
	end
end

always @(posedge clk) begin
	if (state != IDLE) begin
		txd <= txd_data[7 - state];
		tx_en <= 1'b1;
	end else if (tx_en && envia) begin
		txd <= 8'h0;
		tx_en <= 1'b0;
	end
end

function [31:0] crc32(input_t data);
	input bit [31:0] data;

	reg [31:0] crc = 32'hDEBB_20E3;
	int i, j;

	for (i = 0; i < 4 * (data/8 + (data%8 != 0)); i = i + 8) begin
		crc_reg = {crc[23:0], data[i+7:i]};
		for (j = 0; j < 8; j = j + 1) begin
			if (crc_reg[0]) begin
				crc_poly <= crc_poly << 1;
				crc_reg = {~(crc_poly[31:24]), crc_reg[30:0]};
			end else begin
				crc_poly <= crc_poly << 1;
			end
		end
		crc_reg = crc_reg >> 1;
	end
	return ~crc_reg & 32'hFFFF_FFFF;
endfunction

endmodule
