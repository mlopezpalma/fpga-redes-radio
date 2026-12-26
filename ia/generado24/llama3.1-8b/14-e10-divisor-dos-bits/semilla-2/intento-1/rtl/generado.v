module divisor_dos_bits #(
  parameter W = 32
) (
  input clk,
  input rst,
  output reg ocupado,
  output reg por_cero,
  output reg [W - 1:0] dividendo,
  output reg [W - 1:0] divisor,
  output reg [W - 1:0] cociente,
  output reg [W - 1:0] resto,
  input [2:0] avs_address,
  input avs_read,
  input avs_write,
  input [31:0] avs_writedata,
  input [3:0] avs_byteenable,
  output avs_waitrequest,
  output reg [W - 1:0] avs_readdata
);

reg [W-2:0] cuenta;
reg [W-1:0] mw;

initial begin
  mw = (1 << W) - 1;
end

always @(posedge clk)
begin
  if (rst)
    begin
      ocupado <= 0;
      por_cero <= 0;
      dividendo <= 0;
      divisor <= 0;
      cociente <= 0;
      resto <= 0;
      cuenta <= 0;
    end
  else
    begin
      case (avs_address)
        2: begin
            if (avs_write && ~occuapdo)
              dividendo[31:avsb_byteenable] <= avs_writedata[31:avsb_byteenable];
          end
        3: begin
            if (avs_write && ~occuapdo)
              divisor[31:avsb_byteenable] <= avs_writedata[31:avsb_byteenable];
            else
              begin
                cociente <= dividendo;
                resto <= 0;
                cuenta <= W/2;
                ocupado <= 1;
                por_cero <= (divisor == 0);
              end
          end
        default:
          if (avs_read)
            avs_readdata <= {ID, (int(ocupado) << 1) | int(por_cero), dividendo,
                            divisor, cociente, resto}[avs_address];
      endcase
    end
end

always @(posedge clk)
begin
  if (~occuapdo && ~por_cero)
    begin
      mw <= (1 << W) - 1;
      case (cuenta)
        0: begin
              ocupado <= 0;
            end
        default:
          begin
            mw <= (mw >> 2);
            if (divisor[31] == dividendo[31])
              begin
                cociente <= cociente << 2;
                resto <= (resto << 1) | (cociente >> W-1 & 1);
              end
            else
              begin
                cociente <= (cociente << 1) | (divisor[31] == dividendo[31]);
                mw <= mw << 1;
                if (mw >= divisor)
                  begin
                    mw <= mw - divisor;
                    resto <= (resto << 1);
                  end
              end
            cuenta <= cuenta - 1;
          end
      endcase
    end
end

always @(avs_address or avs_read or avs_write or avs_writedata or avsb_byteenable)
begin
  mw = (1 << W) - 1;
  case (avs_address)
    2: begin
         if (avs_write && ~occuapdo)
           dividendo[31:avsb_byteenable] <= avs_writedata[31:avsb_byteenable];
       end
    3: begin
         if (avs_write && ~occuapdo)
           divisor[31:avsb_byteenable] <= avs_writedata[31:avsb_byteenable];
       end
    default:
      if (avs_read)
        begin
          mw = mw & {~(1 << avs_address), 1'b1, ~(1 << avs_address)};
          mw = mw | {1'b0, 1'b1, 1'b0};
        end
  endcase
end

always @(posedge clk)
begin
  if (avs_read)
    begin
      case (avs_address)
        2: begin
             dividendo <= {~(1 << avs_address), 1'b1, ~(1 << avs_address)} & dividendo;
           end
        3: begin
             divisor <= {~(1 << avs_address), 1'b1, ~(1 << avs_address)} & divisor;
           end
        default:
          mw = mw | {1'b0, 1'b1, 1'b0};
      endcase
    end
end

always @(posedge clk)
begin
  if (avs_write && ~occuapdo)
    begin
      case (avs_address)
        2: begin
             dividendo[31:avsb_byteenable] <= avs_writedata[31:avsb_byteenable];
           end
        3: begin
             divisor[31:avsb_byteenable] <= avs_writedata[31:avsb_byteenable];
           end
      endcase
    end
end

always @(posedge clk)
begin
  if (avs_address == 4 || avs_address == 5)
    mw = mw | {1'b0, 1'b1, 1'b0};
end

assign avs_waitrequest = (occuapdo && (cuenta > 2 || cuenta == 0));
