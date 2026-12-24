-- Envoltorio para el banco: el mismo array con N = 8 (64 PE)
library ieee;
use ieee.std_logic_1164.all;

entity sistolico8 is
  port (
    clk, rst, ent_val, ent_pri, ent_ult : in  std_logic;
    a_col, b_fila                       : in  std_logic_vector(63 downto 0);
    sal_val                             : out std_logic;
    c                                   : out std_logic_vector(8*8*24-1 downto 0));
end entity;

architecture rtl of sistolico8 is
begin
  u : entity work.sistolico generic map (N => 8, W => 8, ACC => 24)
    port map (clk => clk, rst => rst, ent_val => ent_val, ent_pri => ent_pri,
              ent_ult => ent_ult, a_col => a_col, b_fila => b_fila,
              sal_val => sal_val, c => c);
end architecture;
