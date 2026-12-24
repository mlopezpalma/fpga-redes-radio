-- Ejercicio 10: el producto de 08b con vuelta (fixed_wrap) en vez de
-- saturación, y una salida desb que avisa de que el resultado no cabía.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.fixed_float_types.all;
use ieee.fixed_pkg.all;

entity producto_vuelta is
  generic (W : positive := 16; F : natural := 15);
  port (
    clk  : in  std_logic;
    rst  : in  std_logic;
    a    : in  signed(W-1 downto 0);
    b    : in  signed(W-1 downto 0);
    y    : out signed(W-1 downto 0);
    desb : out std_logic);
end entity;

architecture rtl of producto_vuelta is
  constant L : integer := W - F - 1;
  subtype q_t is sfixed(L downto -F);
  signal p : sfixed(2*L + 1 downto -2*F);
begin
  process (clk)
    variable v, s : q_t;
  begin
    if rising_edge(clk) then
      if rst = '1' then
        p <= (others => '0');
        y <= (others => '0');
        desb <= '0';
      else
        p <= to_sfixed(std_logic_vector(a), q_t'high, q_t'low) *
             to_sfixed(std_logic_vector(b), q_t'high, q_t'low);
        v := resize(p, q_t'high, q_t'low, fixed_wrap, fixed_round);
        s := resize(p, q_t'high, q_t'low, fixed_saturate, fixed_round);
        y <= signed(to_slv(v));
        desb <= '1' when v /= s else '0';
      end if;
    end if;
  end process;
end architecture;
