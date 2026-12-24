-- Eco con realimentación (31a) en VHDL-2008: la misma entidad que eco.v.
--   y[n] = sat( x[n] + g·y[n-d] ),  g en Q1.(W-1), redondeo al más cercano
-- Una muestra cada 3 ciclos como mucho. rst no borra la memoria.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity eco is
  generic (W : positive := 16; AW : positive := 12);
  port (
    clk, rst, val_ent : in  std_logic;
    x                 : in  signed(W-1 downto 0);
    d                 : in  unsigned(AW-1 downto 0);
    g                 : in  signed(W-1 downto 0);
    val_sal           : out std_logic;
    y                 : out signed(W-1 downto 0));
end entity;

architecture rtl of eco is
  type memoria is array (0 to 2**AW - 1) of signed(W-1 downto 0);
  signal mem    : memoria := (others => (others => '0'));
  signal wp     : unsigned(AW-1 downto 0) := (others => '0');
  signal q, xr  : signed(W-1 downto 0) := (others => '0');
  signal p      : signed(2*W-1 downto 0) := (others => '0');
  signal ys     : signed(W-1 downto 0);
  signal v1, v2 : std_logic := '0';
  constant MAXI  : signed(W+1 downto 0) := to_signed(2**(W-1) - 1, W+2);
  constant MINI  : signed(W+1 downto 0) := to_signed(-2**(W-1), W+2);
  constant MEDIO : signed(2*W-1 downto 0) := shift_left(to_signed(1, 2*W), W-2);
begin
  -- redondeo al más cercano, suma y saturación (combinacional)
  process (all)
    variable s : signed(W+1 downto 0);
  begin
    s := resize(xr, W+2) + resize(shift_right(p + MEDIO, W-1), W+2);
    if s > MAXI then
      ys <= resize(MAXI, W);
    elsif s < MINI then
      ys <= resize(MINI, W);
    else
      ys <= resize(s, W);
    end if;
  end process;

  process (clk)
  begin
    if rising_edge(clk) then
      if val_ent = '1' then                    -- la BRAM: lee y[n-d]
        q  <= mem(to_integer(wp - d));
        xr <= x;
      end if;
      if v2 = '1' then                         -- y escribe y[n]
        mem(to_integer(wp)) <= ys;
      end if;
      p <= q * g;
      if rst = '1' then
        v1 <= '0';  v2 <= '0';  val_sal <= '0';  wp <= (others => '0');
      else
        v1 <= val_ent;  v2 <= v1;  val_sal <= v2;
        if v2 = '1' then
          y  <= ys;
          wp <= wp + 1;
        end if;
      end if;
    end if;
  end process;
end architecture;
