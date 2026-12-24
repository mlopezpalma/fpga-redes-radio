-- DAC sigma-delta de 1 bit, de orden 1 o 2 (la misma entidad que
-- sigma_delta.v). Integradores de W + G bits en complemento a dos.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sigma_delta is
  generic (
    W     : positive := 16;   -- bits de la entrada x (con signo)
    ORDEN : positive := 2;    -- 1 o 2
    G     : positive := 5     -- bits de guarda de los integradores
  );
  port (
    clk : in  std_logic;
    rst : in  std_logic;
    x   : in  signed(W-1 downto 0);
    y   : out std_logic
  );
end entity;

architecture rtl of sigma_delta is
  constant B  : positive := W + G;
  constant FS : signed(B-1 downto 0) := shift_left(to_signed(1, B), W-1);
  signal w1, w2 : signed(B-1 downto 0) := (others => '0');
  signal s      : std_logic;
begin
  -- el cuantificador es el bit de signo del último integrador
  s <= w2(B-1) when ORDEN = 2 else w1(B-1);
  y <= not s;

  process (clk)
    variable v : signed(B-1 downto 0);
  begin
    if rising_edge(clk) then
      v := -FS when s = '1' else FS;
      if rst = '1' then
        w1 <= (others => '0');
        w2 <= (others => '0');
      else
        w1 <= w1 + resize(x, B) - v;
        if ORDEN = 2 then
          w2 <= w2 + w1 - shift_left(v, 1);
        end if;
      end if;
    end if;
  end process;
end architecture;
