-- El CIC de 29a con R = 5, N = 3, M = 2 y 12 → 14 bits, para su segundo banco.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity cic_dec_r5 is
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    x     : in  signed(11 downto 0);
    x_val : in  std_logic;
    y     : out signed(13 downto 0);
    y_val : out std_logic);
end entity;

architecture rtl of cic_dec_r5 is
begin
  u : entity work.cic_dec
    generic map (R => 5, N => 3, M => 2, WIN => 12, WOUT => 14)
    port map (clk => clk, rst => rst, x => x, x_val => x_val,
              y => y, y_val => y_val);
end architecture;
