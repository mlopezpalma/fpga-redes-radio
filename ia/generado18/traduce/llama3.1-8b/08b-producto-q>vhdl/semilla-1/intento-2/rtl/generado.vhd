library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity producto_q is
  Generic (
    W : integer := 16; -- bits de a, b e y (con signo)
    F : integer := 15   -- bits fraccionarios
  );
  Port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    a       : in  signed(W-1 downto -W);
    b       : in  signed(W-1 downto -W);
    y       : out signed(W-1 downto -W)
  );
end producto_q;

architecture Behavioral of producto_q is
  signal p   : signed(2*W-1 downto -2*W); -- producto exacto de 2W bits, con 2F fraccionarios (un DSP)
begin

  -- etapa 1: producto exacto de 2W bits, con 2F fraccionarios (un DSP)
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        p <= to_signed(0, 2*W);
      else
        p <= a * b;
      end if;
    end if;
  end process;

  -- etapa 2: redondeo al par al quitar F bits: suma 2^(F-1) - 1 más el bit que se queda; con empate exacto solo sube si ese bit es 1
  signal mitad : signed(2*W downto -2*W);
  signal r     : signed(2*W downto -2*W);
  signal q     : signed(W-1 downto -W);

  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        y <= to_signed(0, W);
      else
        mitad <= (to_unsigned(1 <<< (F - 1), 2*W)) - to_unsigned(1, 2*W) + p(F);
        r     <= p + mitad;
        q     <= r(W-1 downto F);

        if q > to_signed((1 <<< (W-1)), W) then
          y <= to_signed((1 <<< (W-1)), W);
        elsif q < to_signed(0, W) then
          y <= to_signed(0, W);
        else
          y <= q;
        end if;
      end if;
    end if;
  end process;

end Behavioral;
